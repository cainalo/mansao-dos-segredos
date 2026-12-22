/// Tela inicial da Turmora (integração 4.4.0 + ambiente da noite).
///
/// Primeiros 10 segundos, sem rolagem vertical e nada escondido:
///
/// * topo: personagem (avatar com itens equipados da loja), nome,
///   título equipado, moedas e sequência de dias;
/// * **Criar noite de jogos** em destaque — a experiência em grupo
///   desde o início (ambiente: entrar, montar personagem, navegar
///   pelos jogos, votar, fila da noite, configuração votada);
/// * Jogar sozinho e Entrar com QR logo abaixo;
/// * os 7 jogos em grade que cabe inteira (REMATE, STOP, RABISCO,
///   FARSANTE, CORPO FALA, CODINOME, DEVANEIO — nome + subtítulo),
///   tocar abre a capa do jogo e o toque seguinte entra;
/// * Ranking, Loja, Coleção e Missões do dia visíveis, com selo
///   quando há moeda de missão para resgatar.
///
/// O fluxo antigo (card → capa → escolha de modo → configurar)
/// continua funcionando; ele só não é mais o único caminho.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../game/missoes_progressao.dart';
import '../game/ranking_loja.dart';
import '../multiplayer/install_server.dart';
import '../multiplayer/local_ip.dart';
import '../multiplayer/protocol.dart';
import '../services/app_update_service.dart';
import '../services/sound_service.dart';
import 'brand.dart';
import 'capa_jogo.dart';
import 'game_guide.dart';
import 'integracao_turmora.dart';
import 'missoes_screen.dart';
import 'motion.dart';
import 'party_common.dart' show ModoDeJogo;
import 'player_avatar.dart';
import 'ranking_loja_screen.dart';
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

  /// Perfil salvo puro (o editor edita este) e o mesmo perfil com
  /// os itens equipados da loja, para exibição.
  PlayerProfile _profile = const PlayerProfile();
  PlayerProfile _profileExibicao = const PlayerProfile();

  /// Moedas, título, sequência e missões resgatáveis do jogador.
  int _moedas = 0;
  String? _tituloEquipado;
  int _sequencia = 0;
  int _moedasMissoesResgataveis = 0;

  AppUpdate? _availableUpdate;
  File? _downloadedUpdate;
  bool _checkingUpdate = true;
  bool _updateCheckInFlight = false;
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
    ServicoDeSom.instancia.tocarTrilhaApp();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        mounted &&
        (ModalRoute.of(context)?.isCurrent ?? true)) {
      _checkForUpdates();
      _loadProfile();
    }
  }

  /// Recarrega perfil + moedas/título/sequência/missões (a home
  /// mostra o estado de verdade, não o da abertura do app).
  Future<void> _loadProfile() async {
    final profile = await PlayerProfile.load();
    final exibicao = await aplicarEquipados(profile);
    var moedas = 0;
    String? titulo;
    var sequencia = 0;
    var resgataveis = 0;
    try {
      final ranking = await RankingLojaStore.carregar();
      moedas = ranking.perfil(profile.nome)?.moedas ?? 0;
      final progressao = await ProgressaoStore.carregar();
      titulo = progressao.tituloEquipado?.nome;
      sequencia = progressao.sequenciaAtual();
      resgataveis = progressao.moedasResgataveis();
    } catch (_) {
      // Sem persistência legível, a home abre com os padrões.
    }
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _profileExibicao = exibicao;
      _moedas = moedas;
      _tituloEquipado = titulo;
      _sequencia = sequencia;
      _moedasMissoesResgataveis = resgataveis;
    });
  }

  Future<void> _personalizar() async {
    final profile = await showPlayerProfileSheet(context, initial: _profile);
    if (profile != null && mounted) {
      setState(() => _profile = profile);
    }
    await _loadProfile();
  }

  /// Abre uma tela e, ao voltar, retoma a trilha e recarrega o
  /// topo (moedas/missões podem ter mudado jogando).
  Future<void> _open(Future<void> Function() abrir) async {
    await abrir();
    if (mounted) {
      ServicoDeSom.instancia.tocarTrilhaApp();
      await _loadProfile();
      _checkForUpdates();
    }
  }

  void _mostrarGuia(JogoTurmora jogo) => showGameGuide(context, jogo.guia);

  /// Criar noite de jogos: o ambiente da noite (ver
  /// `abrirNoiteDeJogos` em `integracao_turmora.dart` — hoje solo
  /// com bots e jogos reais da fila; o ambiente com a turma pelo
  /// QR é a próxima etapa imediata, com o protocolo já
  /// especificado no modelo).
  void _criarNoiteDeJogos() =>
      unawaited(_open(() => abrirNoiteDeJogos(context)));

  void _jogarSozinho() {
    ServicoDeSom.instancia.efeito(EfeitoSonoro.toque);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        decoration: const BoxDecoration(
          color: TurmoraColors.backgroundLight,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          border: Border(
            top: BorderSide(color: TurmoraColors.yellow, width: 3),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Jogar sozinho',
              style: TextStyle(
                color: TurmoraColors.paper,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Escolha o jogo: os bots entram na mesa com você.',
              style: TextStyle(
                color: TurmoraColors.muted,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            for (final jogo in JogoTurmora.values) ...[
              _LinhaEscolhaJogo(
                jogo: jogo,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  unawaited(
                    _open(
                      () => abrirJogoTurmora(
                        context,
                        jogo,
                        modoInicial: ModoDeJogo.solo,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 9),
            ],
          ],
        ),
      ),
    );
  }

  void _abrirRankingLoja(RankingLojaAba aba) {
    unawaited(
      _open(
        () => Navigator.of(context).push(
          turmoraRoute<void>(
            RankingLojaScreen(
              nomeJogador: _profile.nome.trim().isEmpty
                  ? 'Você'
                  : _profile.nome.trim(),
              avatarId: _profile.avatarId,
              corId: _profile.corId,
              estiloEncode: _profile.estilo.encode(),
              abaInicial: aba,
            ),
          ),
        ),
      ),
    );
  }

  void _abrirMissoes() {
    unawaited(
      _open(
        () => Navigator.of(context)
            .push(turmoraRoute<void>(MissoesScreen(perfil: _profileExibicao))),
      ),
    );
  }

  bool _abrindoQrDownload = false;

  /// BAIXAR APP: o QR aponta para a página própria da Turmora,
  /// servida por este celular na Wi-Fi (`/install` + `/download`
  /// com o APK embutido). Nunca para GitHub ou página externa:
  /// sem rede local ou sem APK embutido, avisa e não mostra QR.
  Future<void> _showDownloadQr() async {
    if (_abrindoQrDownload) return;
    setState(() => _abrindoQrDownload = true);
    TurmoraInstallServer? server;
    try {
      final ipFuture = detectLocalIp();
      Uint8List? installerApk;
      try {
        final data = await rootBundle.load('assets/installer/Turmora.apk');
        installerApk = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
      } catch (_) {
        installerApk = null;
      }
      final ip = await ipFuture;
      if (!mounted) return;
      if (ip == null ||
          ip.isEmpty ||
          installerApk == null ||
          installerApk.isEmpty) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) =>
              const BaixarTurmoraDialog(installData: null),
        );
        return;
      }
      server = TurmoraInstallServer(installerApk: installerApk);
      await server.start();
      if (!mounted) return;
      final installData = installUrl(host: ip, port: server.actualPort);
      await showDialog<void>(
        context: context,
        builder: (dialogContext) =>
            BaixarTurmoraDialog(installData: installData),
      );
    } catch (_) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) =>
              const BaixarTurmoraDialog(installData: null),
        );
      }
    } finally {
      await server?.stop();
      if (mounted) setState(() => _abrindoQrDownload = false);
    }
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

  /// Painel de atualização: só ocupa espaço quando há algo a dizer
  /// (verificando, erro ou atualização disponível — esta última
  /// também abre o modal bloqueante). Atualizado = silêncio, para
  /// a grade de jogos caber sem rolagem.
  Widget _updatePanel() {
    if (_checkingUpdate) {
      return const Padding(
        padding: EdgeInsets.only(top: 8),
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
      return const SizedBox.shrink();
    }
    if (_availableUpdate == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 6),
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
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF253B49),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: TurmoraColors.mint.withValues(alpha: 0.55)),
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
          const SizedBox(height: 10),
          SizedBox(
            height: 46,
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
          child: LayoutBuilder(
            builder: (context, constraints) {
              final deitada = constraints.maxWidth > constraints.maxHeight;
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: deitada ? _conteudoDeitado() : _conteudoEmPe(),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _cabecalho() {
    return Row(
      children: [
        const Flexible(
          child: TurmoraLogo(markSize: 40, showTagline: false, compact: true),
        ),
        const SizedBox(width: 8),
        const BotaoDeSom(),
        const SizedBox(width: 8),
        TurmoraPressable(
          scale: 0.94,
          child: GestureDetector(
            onTap: _abrindoQrDownload ? null : _showDownloadQr,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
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
    );
  }

  /// Personagem + nome + título + moedas + sequência, num toque
  /// para personalizar.
  Widget _faixaPersonagem() {
    final nome = _profile.nome.trim();
    final cor = corDoJogador(_profileExibicao.corId);
    final detalhes = [
      ?_tituloEquipado,
      if (_sequencia > 0)
        'sequência de $_sequencia ${_sequencia == 1 ? 'dia' : 'dias'}',
      if (_tituloEquipado == null && _sequencia == 0)
        '${avatarOption(_profile.avatarId).name} · '
            '${colorOption(_profile.corId).name}',
    ].join(' · ');
    return Semantics(
      button: true,
      label: nome.isEmpty
          ? 'Escolher seu personagem'
          : 'Seu personagem: $nome, $_moedas moedas. Toque para personalizar',
      child: Material(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _personalizar,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: cor.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                PlayerAvatar(
                  avatarId: _profileExibicao.avatarId,
                  corId: _profileExibicao.corId,
                  size: 50,
                  estilo: _profileExibicao.estilo,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SEU PERSONAGEM',
                        style: TextStyle(
                          color: TurmoraColors.muted,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.3,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        nome.isEmpty ? 'Escolha como a turma vai te ver' : nome,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: TurmoraColors.paper,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        detalhes,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: TurmoraColors.muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: TurmoraColors.yellow.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: TurmoraColors.yellow.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.monetization_on_rounded,
                        color: TurmoraColors.yellow,
                        size: 17,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$_moedas',
                        style: const TextStyle(
                          color: TurmoraColors.paper,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.edit_rounded,
                  color: TurmoraColors.muted,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// O botão da noite: a experiência em grupo desde o início.
  Widget _botaoNoite({bool compacto = false}) {
    return TurmoraPressable(
      scale: 0.98,
      child: Semantics(
        button: true,
        label:
            'Criar noite de jogos: a turma entra, monta o personagem, '
            'vota nos jogos e o app monta a fila da noite',
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: _criarNoiteDeJogos,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: compacto ? 14 : 18,
                vertical: compacto ? 10 : 14,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFC83D), Color(0xFFFF7A1A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: TurmoraColors.ink, width: 2.5),
                boxShadow: const [
                  BoxShadow(color: TurmoraColors.ink, offset: Offset(0, 5)),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: compacto ? 44 : 52,
                    height: compacto ? 44 : 52,
                    decoration: BoxDecoration(
                      color: TurmoraColors.ink,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      Icons.groups_rounded,
                      color: TurmoraColors.yellow,
                      size: compacto ? 26 : 30,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Criar noite de jogos',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: TurmoraColors.ink,
                            fontSize: compacto ? 19 : 21,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                            height: 1.05,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'A turma entra, monta o personagem, vota nos '
                          'jogos e o app monta a fila da noite.',
                          maxLines: compacto ? 2 : 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: const Color(0xCC21183E),
                            fontSize: compacto ? 12 : 12.5,
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: TurmoraColors.ink,
                    size: 26,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _botoesSoloEntrar() {
    return Row(
      children: [
        Expanded(
          child: _BotaoSecundarioHome(
            icone: Icons.smart_toy_rounded,
            rotulo: 'Jogar sozinho',
            detalhe: 'bots na mesa',
            cor: TurmoraColors.mint,
            onTap: _jogarSozinho,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _BotaoSecundarioHome(
            icone: Icons.qr_code_scanner_rounded,
            rotulo: 'Entrar com QR',
            detalhe: 'sala do anfitrião',
            cor: TurmoraColors.blue,
            onTap: () => unawaited(_open(() => entrarComQrTurmora(context))),
          ),
        ),
      ],
    );
  }

  /// Ranking · Loja · Coleção · Missões — visíveis, nada escondido.
  Widget _entradas() {
    return Row(
      children: [
        Expanded(
          child: _EntradaHome(
            icone: Icons.emoji_events_rounded,
            rotulo: 'Ranking',
            cor: TurmoraColors.yellow,
            onTap: () => _abrirRankingLoja(RankingLojaAba.ranking),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _EntradaHome(
            icone: Icons.storefront_rounded,
            rotulo: 'Loja',
            cor: TurmoraColors.coral,
            onTap: () => _abrirRankingLoja(RankingLojaAba.loja),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _EntradaHome(
            icone: Icons.checkroom_rounded,
            rotulo: 'Coleção',
            cor: TurmoraColors.mint,
            onTap: () => _abrirRankingLoja(RankingLojaAba.colecao),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _EntradaHome(
            icone: Icons.flag_rounded,
            rotulo: 'Missões',
            cor: TurmoraColors.blue,
            selo: _moedasMissoesResgataveis > 0
                ? '+$_moedasMissoesResgataveis'
                : null,
            onTap: _abrirMissoes,
          ),
        ),
      ],
    );
  }

  Widget _gradeJogos({required int colunas}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const respiro = 11.0;
        final linhas = (JogoTurmora.values.length / colunas).ceil();
        final largura =
            (constraints.maxWidth - respiro * (colunas - 1)) / colunas;
        final altura =
            (constraints.maxHeight - respiro * (linhas - 1)) / linhas;
        return Wrap(
          spacing: respiro,
          runSpacing: respiro,
          children: [
            for (var i = 0; i < JogoTurmora.values.length; i++)
              SizedBox(
                width: largura,
                height: altura,
                child: TurmoraEntrance(
                  index: i,
                  child: _GameCard(
                    jogo: JogoTurmora.values[i],
                    onTap: () => unawaited(
                      _open(
                        () => abrirJogoTurmora(context, JogoTurmora.values[i]),
                      ),
                    ),
                    onComoJogar: () => _mostrarGuia(JogoTurmora.values[i]),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _conteudoEmPe() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho(),
        AnimatedSize(
          duration: TurmoraMotion.swap,
          curve: TurmoraMotion.curve,
          alignment: Alignment.topCenter,
          child: _updatePanel(),
        ),
        const SizedBox(height: 12),
        _faixaPersonagem(),
        const SizedBox(height: 12),
        _botaoNoite(),
        const SizedBox(height: 10),
        _botoesSoloEntrar(),
        const SizedBox(height: 14),
        const _SectionLabel(text: 'JOGOS DA TURMA'),
        const SizedBox(height: 9),
        Expanded(child: _gradeJogos(colunas: 2)),
        const SizedBox(height: 12),
        _entradas(),
      ],
    );
  }

  Widget _conteudoDeitado() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _cabecalho(),
              AnimatedSize(
                duration: TurmoraMotion.swap,
                curve: TurmoraMotion.curve,
                alignment: Alignment.topCenter,
                child: _updatePanel(),
              ),
              const SizedBox(height: 10),
              _faixaPersonagem(),
              const SizedBox(height: 10),
              Expanded(child: _botaoNoite(compacto: true)),
              const SizedBox(height: 10),
              _botoesSoloEntrar(),
              const SizedBox(height: 10),
              _entradas(),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _SectionLabel(text: 'JOGOS DA TURMA'),
              const SizedBox(height: 9),
              Expanded(child: _gradeJogos(colunas: 3)),
            ],
          ),
        ),
      ],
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

class _BotaoSecundarioHome extends StatelessWidget {
  const _BotaoSecundarioHome({
    required this.icone,
    required this.rotulo,
    required this.detalhe,
    required this.cor,
    required this.onTap,
  });

  final IconData icone;
  final String rotulo;
  final String detalhe;
  final Color cor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TurmoraPressable(
      scale: 0.97,
      child: Semantics(
        button: true,
        label: '$rotulo, $detalhe',
        child: Material(
          color: TurmoraColors.surface,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: cor.withValues(alpha: 0.65)),
              ),
              child: Row(
                children: [
                  Icon(icone, color: cor, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rotulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: TurmoraColors.paper,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          detalhe,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: TurmoraColors.muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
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

class _EntradaHome extends StatelessWidget {
  const _EntradaHome({
    required this.icone,
    required this.rotulo,
    required this.cor,
    required this.onTap,
    this.selo,
  });

  final IconData icone;
  final String rotulo;
  final Color cor;
  final VoidCallback onTap;
  final String? selo;

  @override
  Widget build(BuildContext context) {
    return TurmoraPressable(
      scale: 0.96,
      child: Semantics(
        button: true,
        label: selo == null ? rotulo : '$rotulo, $selo moedas para resgatar',
        child: Material(
          color: TurmoraColors.surface,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: cor.withValues(alpha: 0.55)),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(icone, color: cor, size: 23),
                        const SizedBox(height: 4),
                        Text(
                          rotulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: TurmoraColors.paper,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (selo != null)
                    Positioned(
                      top: -16,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: TurmoraColors.coral,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: TurmoraColors.ink,
                            width: 1.4,
                          ),
                        ),
                        child: Text(
                          selo!,
                          style: const TextStyle(
                            color: TurmoraColors.paper,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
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
    );
  }
}

class _LinhaEscolhaJogo extends StatelessWidget {
  const _LinhaEscolhaJogo({required this.jogo, required this.onTap});

  final JogoTurmora jogo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final identidade = jogo.guia.identidade;
    return Material(
      color: identidade.fundo,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: identidade.destaque.withValues(alpha: 0.8),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      jogo.nome,
                      style: const TextStyle(
                        color: TurmoraColors.paper,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      jogo.subtitulo,
                      style: TextStyle(
                        color: identidade.destaqueSecundario,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.play_arrow_rounded,
                color: identidade.destaqueSecundario,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Card de um jogo na grade da home: a capa ocupa o card inteiro
/// (o REMATE usa a arte vetorial do mural, sem imagem antiga) e só
/// aparecem nome criativo, subtítulo e jogadores. Tocar abre a
/// capa do jogo; o botãozinho abre o guia sem entrar.
class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.jogo,
    required this.onTap,
    required this.onComoJogar,
  });

  final JogoTurmora jogo;
  final VoidCallback onTap;
  final VoidCallback onComoJogar;

  @override
  Widget build(BuildContext context) {
    final identidade = jogo.guia.identidade;
    return TurmoraPressable(
      child: Semantics(
        button: true,
        label: '${jogo.nome}, ${jogo.subtitulo}, 1 a 12 jogadores',
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: identidade.destaque.withValues(alpha: 0.85),
              width: 1.6,
            ),
            boxShadow: [
              BoxShadow(
                color: identidade.destaque.withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(21),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (jogo == JogoTurmora.remate)
                  ArteCapaJogo(jogo: jogo)
                else
                  Image.asset(
                    jogo.guia.capa,
                    fit: BoxFit.cover,
                    errorBuilder: (context, erro, pilha) =>
                        ColoredBox(color: identidade.fundo),
                  ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        identidade.fundo.withValues(alpha: 0.9),
                      ],
                      stops: const [0.35, 1],
                    ),
                  ),
                ),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 26,
                            height: 4,
                            decoration: BoxDecoration(
                              color: identidade.destaqueSecundario,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              jogo.nome,
                              maxLines: 1,
                              style: const TextStyle(
                                color: TurmoraColors.paper,
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.3,
                                shadows: [
                                  Shadow(
                                    color: Color(0x99000000),
                                    offset: Offset(0, 1),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Text(
                            jogo.subtitulo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: TurmoraColors.paper.withValues(alpha: 0.9),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              shadows: const [
                                Shadow(
                                  color: Color(0x99000000),
                                  offset: Offset(0, 1),
                                  blurRadius: 5,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 1),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.groups_rounded,
                                  size: 12,
                                  color: identidade.destaqueSecundario,
                                ),
                                const SizedBox(width: 5),
                                const Text(
                                  '1 a 12 jogadores',
                                  style: TextStyle(
                                    color: TurmoraColors.paper,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: Material(
                    color: identidade.fundo.withValues(alpha: 0.62),
                    shape: CircleBorder(
                      side: BorderSide(
                        color: identidade.destaque.withValues(alpha: 0.9),
                        width: 1.4,
                      ),
                    ),
                    child: IconButton(
                      tooltip: 'Como jogar',
                      visualDensity: VisualDensity.compact,
                      iconSize: 18,
                      icon: Icon(
                        Icons.menu_book_rounded,
                        color: identidade.destaqueSecundario,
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

/// Diálogo do botão BAIXAR APP. [installData] é sempre o endereço
/// local da página própria (`http://IP:porta/install`), servida por
/// este celular; nulo mostra só o aviso, sem QR externo de reserva.
class BaixarTurmoraDialog extends StatelessWidget {
  const BaixarTurmoraDialog({super.key, required this.installData});

  final String? installData;

  @override
  Widget build(BuildContext context) {
    final tamanho = MediaQuery.sizeOf(context);
    final deitado = tamanho.width > tamanho.height;
    final qrSize = deitado
        ? (tamanho.height - 132).clamp(150.0, 300.0)
        : (tamanho.shortestSide - 148).clamp(180.0, 300.0);
    final textos = Column(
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
        Text(
          installData == null
              ? 'Conecte no Wi-Fi para compartilhar'
              : 'Compartilhe o aplicativo',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: TurmoraColors.paper,
            fontSize: 21,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          installData == null
              ? 'Não consegui abrir a página de instalação neste '
                    'celular. Confira se o Wi-Fi está ligado e '
                    'tente de novo — a Turmora baixa direto '
                    'daqui, sem sair da rede local.'
              : 'No mesmo Wi-Fi, a pessoa aponta a câmera do '
                    'celular ou do tablet para este código e '
                    'abre a página da Turmora servida por este '
                    'aparelho.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: TurmoraColors.muted,
            fontSize: 12,
            height: 1.45,
          ),
        ),
      ],
    );
    final qr = installData == null
        ? null
        : SizedBox(
            width: qrSize + 24,
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                width: qrSize + 24,
                height: qrSize + 24,
                alignment: Alignment.center,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: QrImageView(
                  data: installData!,
                  version: QrVersions.auto,
                  size: qrSize,
                  backgroundColor: Colors.white,
                ),
              ),
            ),
          );
    final fechar = SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.check_rounded),
        label: const Text('Fechar'),
      ),
    );
    return Dialog(
      backgroundColor: TurmoraColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: deitado ? 720 : 460),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
          child: deitado && qr != null
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [textos, const SizedBox(height: 16), fechar],
                      ),
                    ),
                    const SizedBox(width: 22),
                    qr,
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    textos,
                    if (qr != null) ...[const SizedBox(height: 17), qr],
                    const SizedBox(height: 14),
                    fechar,
                  ],
                ),
        ),
      ),
    );
  }
}
