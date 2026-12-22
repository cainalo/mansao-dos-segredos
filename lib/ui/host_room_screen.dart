/// Tela do anfitrião: cria a sala na rede Wi-Fi e mostra apenas o QR de entrada na partida.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../game/ambiente_noite.dart';
import '../multiplayer/host_server.dart';
import '../multiplayer/local_ip.dart';
import '../multiplayer/protocol.dart';
import '../multiplayer/room.dart';
import 'ambiente_noite_screen.dart';
import 'brand.dart';
import 'integracao_turmora.dart' show aplicarEquipados, carregarPerfilLocal;
import 'complete_frase_screen.dart';
import 'devaneio_screen.dart';
import 'golpe_screen.dart';
import 'desenho_screen.dart';
import 'impostor_screen.dart';
import 'mimica_screen.dart';
import 'quem_sou_eu_screen.dart';
import 'lobby_screen.dart';
import 'motion.dart';
import 'player_avatar.dart';
import 'stop_screen.dart';

/// Despacha a tela da partida pelo jogo da sala.
Widget _gameView({
  required Map<String, Object?> view,
  required bool isHost,
  double topInset = 16,
  required void Function(Map<String, Object?> action) onAction,
}) {
  if (view['gameId'] == 'stop') {
    return StopView(
      view: view,
      isHost: isHost,
      topInset: topInset,
      onAction: onAction,
    );
  }
  if (view['gameId'] == 'desenho') {
    return DesenhoView(
      view: view,
      isHost: isHost,
      topInset: topInset,
      onAction: onAction,
    );
  }
  if (view['gameId'] == 'impostor') {
    return ImpostorView(
      view: view,
      isHost: isHost,
      topInset: topInset,
      onAction: onAction,
    );
  }
  if (view['gameId'] == 'mimica') {
    return MimicaView(
      view: view,
      isHost: isHost,
      topInset: topInset,
      onAction: onAction,
    );
  }
  if (view['gameId'] == 'devaneio') {
    return DevaneioView(
      view: view,
      isHost: isHost,
      topInset: topInset,
      onAction: onAction,
    );
  }
  if (view['gameId'] == 'golpe') {
    return GolpeView(
      view: view,
      isHost: isHost,
      topInset: topInset,
      onAction: onAction,
    );
  }
  if (view['gameId'] == 'quem-sou-eu') {
    return QuemSouEuView(
      view: view,
      isHost: isHost,
      topInset: topInset,
      onAction: onAction,
    );
  }
  return CompleteFraseView(
    view: view,
    isHost: isHost,
    topInset: topInset,
    onAction: onAction,
  );
}

class HostRoomScreen extends StatefulWidget {
  const HostRoomScreen({
    super.key,
    required this.adapter,
    this.ambienteNoite = false,
    this.onNoiteAtualizada,
    this.aoTocarSom,
  });

  /// Jogo que a sala vai rodar — ou o adaptador do ambiente da
  /// noite, quando [ambienteNoite] está ligado.
  final GameAdapter adapter;

  /// Ambiente da noite com a turma: a sala dura a noite inteira
  /// (lobby → votação → fila → jogos → placar), um QR só.
  final bool ambienteNoite;

  /// Avisa a integração a cada mudança da noite (registrar
  /// ranking/moedas no fim, uma vez só).
  final void Function(AmbienteNoite ambiente)? onNoiteAtualizada;

  final void Function()? aoTocarSom;

  @override
  State<HostRoomScreen> createState() => _HostRoomScreenState();
}

class _HostRoomScreenState extends State<HostRoomScreen> {
  final _nameController = TextEditingController();
  final _ipController = TextEditingController();
  HostServer? _server;
  StreamSubscription<void>? _subscription;
  String? _detectedIp;
  String? _error;
  bool _starting = false;

  /// Perfil salvo do anfitrião (personagem, cor e apelido).
  PlayerProfile _profile = const PlayerProfile();

  String get _hostIp => _ipController.text.trim().isNotEmpty
      ? _ipController.text.trim()
      : (_detectedIp ?? '');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final profile = await carregarPerfilLocal();
    final ip = await detectLocalIp();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _nameController.text = profile.nome;
      _detectedIp = ip;
    });
  }

  Future<void> _personalizar() async {
    // O editor edita o perfil puro; os equipados da loja entram
    // por cima na hora de jogar, sem assar na personalização.
    final puro = await PlayerProfile.load();
    if (!mounted) return;
    final profile = await showPlayerProfileSheet(
      context,
      initial: puro.copyWith(nome: _nameController.text.trim()),
    );
    if (!mounted) return;
    if (profile != null) {
      final comEquipados = await aplicarEquipados(profile);
      if (!mounted) return;
      setState(() {
        _profile = comEquipados;
        _nameController.text = profile.nome;
      });
    } else {
      final saved = await carregarPerfilLocal();
      if (mounted) {
        setState(() {
          _profile = saved;
          _nameController.text = saved.nome;
        });
      }
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _server?.stop();
    _nameController.dispose();
    _ipController.dispose();
    super.dispose();
  }

  Future<void> _createRoom() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Digite seu nome para criar a sala.');
      return;
    }
    setState(() {
      _starting = true;
      _error = null;
    });
    // Nome editado aqui também atualiza o perfil salvo.
    _profile = _profile.copyWith(nome: name);
    await _profile.save();
    final room = Room(
      code: generateRoomCode(),
      hostName: name,
      adapter: widget.adapter,
      maxPlayers: widget.adapter.maxPlayers,
      hostAvatarId: _profile.avatarId,
      hostCorId: _profile.corId,
      hostEstilo: _profile.estilo.encode(),
    );
    Uint8List? installerApk;
    try {
      final data = await rootBundle.load('assets/installer/Turmora.apk');
      installerApk = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
    } catch (_) {
      // Builds locais sem o asset continuam permitindo abrir a sala.
    }
    final server = HostServer(room: room, installerApk: installerApk);
    try {
      await server.start();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _starting = false;
        _error =
            'Não consegui abrir a sala na porta $multiplayerPort. '
            'Feche outras salas abertas e tente de novo.';
      });
      return;
    }
    _subscription = server.changes.listen((_) {
      if (mounted) setState(() {});
    });
    if (!mounted) {
      await server.stop();
      return;
    }
    setState(() {
      _server = server;
      _starting = false;
    });
  }

  /// Começa a partida direto, sem vinheta de apresentador.
  void _startWithHost(HostServer server) {
    final result = server.startGame();
    if (!result.ok && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result.errorMessage!)));
    }
    setState(() {});
  }

  AmbienteNoite _ambienteDe(HostServer server) =>
      AmbienteNoite.fromJson(server.room.adapter.ambienteJson ?? const {}) ??
      AmbienteNoite(
        anfitriao: JogadorAmbiente(
          id: server.room.host.id,
          nome: server.room.host.name,
          avatarId: server.room.host.avatarId,
          corId: server.room.host.corId,
          estilo: server.room.host.estilo,
        ),
        semente: 1,
      );

  void _acaoAmbiente(HostServer server, Map<String, Object?> acao) {
    final result = server.hostAmbienteAction(acao);
    if (!result.ok && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result.errorMessage!)));
    }
    widget.onNoiteAtualizada?.call(_ambienteDe(server));
    if (mounted) setState(() {});
  }

  Future<void> _montarPersonagemAmbiente(HostServer server) async {
    await _personalizar();
    if (!mounted) return;
    server.room.updateProfile(
      server.room.host.id,
      name: _profile.nome,
      avatarId: _profile.avatarId,
      corId: _profile.corId,
      estilo: _profile.estilo.encode(),
    );
    server.broadcastAmbiente();
    setState(() {});
  }

  void _mostrarQr(HostServer server) {
    final room = server.room;
    // Folha em tela quase cheia e sem rolagem: o QR precisa caber
    // inteiro e legível em pé e deitado (captura do Cainã em
    // 2026-12-19 mostrou o QR cortado na folha curta anterior).
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: TurmoraColors.background,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        final tamanho = MediaQuery.sizeOf(sheetContext);
        final deitado = tamanho.width > tamanho.height;
        return SizedBox(
          height: tamanho.height * (deitado ? 0.96 : 0.94),
          child: QrSalaFolha(
            code: room.code,
            joinData: _hostIp.isEmpty
                ? null
                : joinUrl(
                    host: _hostIp,
                    code: room.code,
                    port: server.actualPort,
                  ),
            installData: _hostIp.isEmpty
                ? null
                : installUrl(
                    host: _hostIp,
                    code: room.code,
                    port: server.actualPort,
                  ),
            hostIp: _hostIp,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final server = _server;
    // Ambiente da noite entre jogos: a tela do ambiente em tela
    // inteira (sem rolagem), conduzindo votação/fila/placar.
    if (server != null &&
        widget.ambienteNoite &&
        server.room.phase == RoomPhase.lobby) {
      return Theme(
        data: turmoraTheme(),
        child: AmbienteNoiteScreen(
          ambiente: _ambienteDe(server),
          jogadorLocalId: server.room.host.id,
          onVoltar: () => Navigator.of(context).pop(),
          onMontarPersonagem: () => _montarPersonagemAmbiente(server),
          onAcao: (acao) => _acaoAmbiente(server, acao),
          onMostrarQr: () => _mostrarQr(server),
          aoTocarSom: widget.aoTocarSom,
        ),
      );
    }
    // Partida em tela inteira: sem cabeçalho, padding nem moldura —
    // só o jogo e um X discreto sobreposto.
    if (server != null && server.room.phase != RoomPhase.lobby) {
      return Theme(
        data: turmoraTheme(),
        child: Scaffold(
          backgroundColor: TurmoraColors.background,
          body: Stack(
            children: [
              Positioned.fill(
                child: _gameView(
                  view: server.room.adapter.viewFor(server.room.host.id),
                  isHost: true,
                  topInset: 56,
                  onAction: (action) {
                    final result = server.hostAct(action);
                    if (!result.ok && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(result.errorMessage!)),
                      );
                    }
                    setState(() {});
                  },
                ),
              ),
              if (widget.ambienteNoite &&
                  server.room.adapter.jogoAmbienteTerminado)
                SafeArea(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: FilledButton.icon(
                        onPressed: () =>
                            _acaoAmbiente(server, {'acao': 'voltar_ambiente'}),
                        icon: const Icon(Icons.nightlight_round, size: 19),
                        label: const Text(
                          'Voltar ao ambiente da noite',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ),
                ),
              SafeArea(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8, top: 4),
                    child: IconButton(
                      icon: const Icon(Icons.close_rounded, size: 22),
                      color: Colors.white.withValues(alpha: 0.75),
                      tooltip: 'Fechar',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Theme(
      data: turmoraTheme(),
      child: Scaffold(
        backgroundColor: TurmoraColors.background,
        body: TurmoraBackground(
          child: Column(
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
                  child: Row(
                    children: [
                      const Expanded(
                        child: TurmoraLogo(
                          markSize: 42,
                          compact: true,
                          showTagline: false,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Fechar',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.close,
                          color: TurmoraColors.paper,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(19, 12, 19, 28),
                  child: TurmoraAnimatedSwap(
                    child: server == null
                        ? KeyedSubtree(
                            key: const ValueKey<String>('criar-sala'),
                            child: _buildSetup(),
                          )
                        : KeyedSubtree(
                            key: ValueKey<String>(
                              server.room.phase == RoomPhase.lobby
                                  ? 'sala-aberta'
                                  : 'partida',
                            ),
                            child: _buildRoom(server),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSetup() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Text(
          widget.ambienteNoite ? 'Criar a noite de jogos' : 'Criar sala',
          style: const TextStyle(
            color: TurmoraColors.paper,
            fontSize: 31,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 9),
        Text(
          widget.ambienteNoite
              ? 'Seu celular organiza a noite inteira. A turma entra pelo QR code, monta o personagem, vota nos jogos e nas configurações — cada um no próprio aparelho, na mesma rede Wi-Fi.'
              : 'Seu celular organiza a partida. Os amigos entram pelo QR code, na mesma rede Wi-Fi, e cada um joga no próprio aparelho.',
          style: TextStyle(
            color: TurmoraColors.muted,
            height: 1.45,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 18),
        PlayerProfileCard(profile: _profile, onTap: _personalizar),
        const SizedBox(height: 14),
        TurmoraPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Seu apelido',
                style: TextStyle(
                  color: TurmoraColors.yellow,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 9),
              TextField(
                controller: _nameController,
                maxLength: 24,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'Como os amigos vão te ver',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'IP do seu celular no Wi-Fi',
                style: TextStyle(
                  color: TurmoraColors.yellow,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 9),
              TextField(
                controller: _ipController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: _detectedIp ?? 'Ex.: 192.168.0.10',
                  helperText: _detectedIp != null
                      ? 'Detectado: $_detectedIp (deixe vazio para usar esse)'
                      : 'Confira o IP nas configurações de Wi-Fi do celular.',
                ),
              ),
            ],
          ),
        ),
        AnimatedSize(
          duration: TurmoraMotion.swap,
          curve: TurmoraMotion.curve,
          alignment: Alignment.topCenter,
          child: _error == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: TurmoraColors.coral,
                      height: 1.4,
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 18),
        TurmoraActionButton(
          label: _starting
              ? 'Abrindo…'
              : widget.ambienteNoite
              ? 'Criar o ambiente e mostrar QR code'
              : 'Criar sala e mostrar QR code',
          icon: Icons.qr_code_2,
          onPressed: _starting ? null : _createRoom,
        ),
      ],
    );
  }

  Widget _buildRoom(HostServer server) {
    final room = server.room;
    final playing = room.phase != RoomPhase.lobby;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!playing) ...[
          const Text(
            'Sala aberta!',
            style: TextStyle(
              color: TurmoraColors.paper,
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Todo mundo no mesmo Wi-Fi. Quem já tem a Turmora entra pelo QR de entrada; quem ainda não tem, instala pelo QR de instalação — direto deste celular, sem internet.',
            style: TextStyle(
              color: TurmoraColors.muted,
              fontSize: 14,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          _RoomCodeChip(code: room.code),
          const SizedBox(height: 16),
          if (_hostIp.isEmpty)
            const _HostAddressNotice()
          else
            TurmoraEntrance(
              child: _QrCard(
                joinData: joinUrl(
                  host: _hostIp,
                  code: room.code,
                  port: server.actualPort,
                ),
                installData: installUrl(
                  host: _hostIp,
                  code: room.code,
                  port: server.actualPort,
                ),
                hostIp: _hostIp,
                code: room.code,
              ),
            ),
          const SizedBox(height: 18),
          LobbyView(
            lobby: room.lobbyJson(playerId: room.host.id),
            myPlayerId: room.host.id,
            isHost: true,
            onStart: () => _startWithHost(server),
          ),
          if (room.adapter.gameId == 'stop') ...[
            const SizedBox(height: 18),
            StopLobbyCategorias(
              view: (room.lobbyJson(playerId: room.host.id)['extraJogo'] as Map)
                  .cast<String, Object?>(),
              isHost: true,
              onAction: (action) {
                final result = server.hostAct(action);
                if (!result.ok && mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(result.errorMessage!)));
                }
                setState(() {});
              },
            ),
          ],
        ] else
          _gameView(
            view: room.adapter.viewFor(room.host.id),
            isHost: true,
            onAction: (action) {
              final result = server.hostAct(action);
              if (!result.ok && mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(result.errorMessage!)));
              }
              setState(() {});
            },
          ),
      ],
    );
  }
}

/// Folha do QR da sala (ambiente da noite): título, código da
/// sala, abas Entrar/Instalar e o QR inteiro, sem rolagem e sem
/// corte em pé ou deitado. O lado do QR sai da altura real
/// disponível — poucos elementos, sem letrinha miúda.
class QrSalaFolha extends StatelessWidget {
  const QrSalaFolha({
    super.key,
    required this.code,
    required this.joinData,
    required this.installData,
    required this.hostIp,
  });

  final String code;
  final String? joinData;
  final String? installData;
  final String hostIp;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(19, 2, 19, 16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final deitado = constraints.maxWidth > constraints.maxHeight;
            // Altura fixa do card além do QR: padding do painel
            // (28) + abas (50) + respiro (12) + moldura branca (24).
            const fixoCard = 114.0;
            // Em pé, título + código + respiros ocupam ~110 acima
            // do card; deitado eles ficam ao lado.
            final qrPorAltura =
                constraints.maxHeight - fixoCard - 16 - (deitado ? 0 : 110);
            final qrPorLargura = deitado
                ? constraints.maxWidth * 0.52 - 52
                : constraints.maxWidth - 52;
            final qrSize =
                (qrPorAltura < qrPorLargura ? qrPorAltura : qrPorLargura).clamp(
                  140.0,
                  320.0,
                );
            final card = joinData == null || installData == null
                ? const _HostAddressNotice()
                : _QrCard(
                    joinData: joinData!,
                    installData: installData!,
                    hostIp: hostIp,
                    code: code,
                    qrSize: qrSize,
                    compacto: true,
                  );
            const titulo = Text(
              'A turma entra por aqui',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: TurmoraColors.paper,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            );
            if (deitado) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        titulo,
                        const SizedBox(height: 14),
                        _RoomCodeChip(code: code),
                      ],
                    ),
                  ),
                  const SizedBox(width: 18),
                  card,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                titulo,
                const SizedBox(height: 12),
                _RoomCodeChip(code: code),
                const SizedBox(height: 12),
                Expanded(child: Center(child: card)),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HostAddressNotice extends StatelessWidget {
  const _HostAddressNotice();

  @override
  Widget build(BuildContext context) {
    return const TurmoraPanel(
      child: Text(
        'Não foi possível identificar o IP do anfitrião. Feche a sala, informe o IP do celular na tela anterior e abra uma nova sala para gerar o QR code.',
        style: TextStyle(color: TurmoraColors.muted, height: 1.4, fontSize: 13),
      ),
    );
  }
}

/// Código da sala em destaque, tocável para copiar.
class _RoomCodeChip extends StatefulWidget {
  const _RoomCodeChip({required this.code});

  final String code;

  @override
  State<_RoomCodeChip> createState() => _RoomCodeChipState();
}

class _RoomCodeChipState extends State<_RoomCodeChip> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    if (!mounted) return;
    setState(() => _copied = true);
    Future<void>.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return TurmoraPressable(
      child: Material(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: _copy,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: TurmoraColors.border),
            ),
            child: Row(
              children: [
                Text(
                  widget.code,
                  style: const TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                  ),
                ),
                const Spacer(),
                AnimatedSwitcher(
                  duration: TurmoraMotion.micro,
                  child: Icon(
                    _copied ? Icons.check_rounded : Icons.copy_rounded,
                    key: ValueKey<bool>(_copied),
                    size: 17,
                    color: _copied ? TurmoraColors.mint : TurmoraColors.muted,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  _copied ? 'Copiado' : 'Copiar',
                  style: TextStyle(
                    color: _copied ? TurmoraColors.mint : TurmoraColors.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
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

/// QR do anfitrião com dois modos bem separados: entrar na partida
/// (para quem já tem o app) e instalar a Turmora (página própria
/// servida por este celular, na rede local).
class _QrCard extends StatefulWidget {
  const _QrCard({
    required this.joinData,
    required this.installData,
    required this.hostIp,
    required this.code,
    this.qrSize = 190,
    this.compacto = false,
  });

  final String joinData;
  final String installData;
  final String hostIp;
  final String code;

  /// Lado do QR em pontos lógicos. Na folha do ambiente ele é
  /// calculado pela altura real da tela, para nunca cortar.
  final double qrSize;

  /// Sem texto explicativo embaixo do QR: só abas e código.
  final bool compacto;

  @override
  State<_QrCard> createState() => _QrCardState();
}

class _QrCardState extends State<_QrCard> {
  bool _installing = false;

  @override
  Widget build(BuildContext context) {
    final accent = _installing ? TurmoraColors.mint : TurmoraColors.yellow;
    return TurmoraPanel(
      padding: EdgeInsets.all(widget.compacto ? 14 : 20),
      child: SizedBox(
        // Largura amarrada ao QR: as abas não estouram a folha.
        width: widget.compacto ? widget.qrSize + 24 : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: widget.compacto
              ? CrossAxisAlignment.stretch
              : CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.055),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: TurmoraColors.border),
              ),
              child: Row(
                children: [
                  _QrModeTab(
                    label: 'Entrar na sala',
                    icon: Icons.qr_code_scanner,
                    selected: !_installing,
                    accent: TurmoraColors.yellow,
                    onTap: () => setState(() => _installing = false),
                  ),
                  _QrModeTab(
                    label: 'Instalar o app',
                    icon: Icons.install_mobile,
                    selected: _installing,
                    accent: TurmoraColors.mint,
                    onTap: () => setState(() => _installing = true),
                  ),
                ],
              ),
            ),
            SizedBox(height: widget.compacto ? 12 : 16),
            TurmoraAnimatedSwap(
              alignment: Alignment.center,
              child: Column(
                key: ValueKey<bool>(_installing),
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(19),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.65),
                        width: 2,
                      ),
                    ),
                    child: QrImageView(
                      data: _installing ? widget.installData : widget.joinData,
                      version: QrVersions.auto,
                      size: widget.qrSize,
                      backgroundColor: Colors.white,
                    ),
                  ),
                  if (!widget.compacto) ...[
                    const SizedBox(height: 14),
                    Text(
                      _installing
                          ? 'Quem ainda não tem a Turmora'
                          : 'Quem já tem a Turmora',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: TurmoraColors.paper,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _installing
                          ? 'Aponte a câmera do celular para abrir a página de instalação servida por este aparelho e baixar o app pela rede local. Depois de instalar, volte aqui e use “Entrar na sala”.'
                          : 'Abra a Turmora, toque em “Entrar na sala” e aponte para este código. IP ${widget.hostIp} · código ${widget.code}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: TurmoraColors.muted,
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QrModeTab extends StatelessWidget {
  const _QrModeTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: TurmoraPressable(
        scale: 0.97,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTap,
            child: AnimatedContainer(
              duration: TurmoraMotion.swap,
              curve: TurmoraMotion.curve,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected
                    ? accent.withValues(alpha: 0.18)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: selected
                      ? accent.withValues(alpha: 0.65)
                      : Colors.transparent,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: selected ? accent : TurmoraColors.muted,
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selected
                            ? TurmoraColors.paper
                            : TurmoraColors.muted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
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
