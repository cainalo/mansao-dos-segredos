/// Tela do anfitrião: cria a sala na rede Wi-Fi, mostra os QR codes
/// (baixar o jogo e entrar na sala), o lobby e o início da partida.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../multiplayer/host_server.dart';
import '../multiplayer/local_ip.dart';
import '../multiplayer/protocol.dart';
import '../multiplayer/room.dart';
import 'complete_frase_screen.dart';
import 'lobby_screen.dart';
import 'theme.dart';
import 'brand.dart';

class HostRoomScreen extends StatefulWidget {
  const HostRoomScreen({super.key, this.adapter});

  /// Jogo que a sala vai rodar; sem adaptador, usa a demonstração.
  final GameAdapter? adapter;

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

  String get _hostIp => _ipController.text.trim().isNotEmpty
      ? _ipController.text.trim()
      : (_detectedIp ?? '');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final ip = await detectLocalIp();
    if (!mounted) return;
    setState(() {
      _nameController.text = prefs.getString('mp_nome') ?? '';
      _detectedIp = ip;
    });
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
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('mp_nome', name);
    final room = Room(
      code: generateRoomCode(),
      hostName: name,
      adapter: widget.adapter,
    );
    final server = HostServer(room: room);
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

  @override
  Widget build(BuildContext context) {
    final server = _server;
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
                        child: TurmoraLogo(markSize: 42, compact: true, showTagline: false),
                      ),
                      IconButton(
                        tooltip: 'Fechar',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close, color: TurmoraColors.paper),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(19, 12, 19, 28),
                  child: server == null ? _buildSetup() : _buildRoom(server),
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
        const Text(
          'Criar sala',
          style: TextStyle(
            color: TurmoraColors.paper,
            fontSize: 31,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 9),
        const Text(
          'Seu celular organiza a partida. Os amigos entram pelo QR code, na mesma rede Wi-Fi, e cada um joga no próprio aparelho.',
          style: TextStyle(color: TurmoraColors.muted, height: 1.45, fontSize: 14),
        ),
        const SizedBox(height: 22),
        TurmoraPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Seu nome',
                style: TextStyle(color: TurmoraColors.yellow, fontWeight: FontWeight.w800),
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
                style: TextStyle(color: TurmoraColors.yellow, fontWeight: FontWeight.w800),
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
        if (_error != null) ...[
          const SizedBox(height: 14),
          Text(_error!, style: const TextStyle(color: TurmoraColors.coral, height: 1.4)),
        ],
        const SizedBox(height: 18),
        TurmoraActionButton(
          label: _starting ? 'Abrindo a sala…' : 'Criar sala e mostrar QR codes',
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
          Text(
            'Mostre os QR codes para os amigos. Código da sala: ${room.code}',
            style: const TextStyle(color: TurmoraColors.muted, fontSize: 14, height: 1.4),
          ),
          const SizedBox(height: 16),
          if (hasInstallPageUrl)
            _QrCard(
              title: '1 · Instalar a Turmora',
              subtitle: 'Aponte a câmera para abrir a página oficial de instalação.',
              data: installPageUrl,
            )
          else
            const _InstallPageNotice(),
          const SizedBox(height: 12),
          _QrCard(
            title: '2 · Entrar na sala',
            subtitle: _hostIp.isEmpty
                ? 'IP não detectado: digite o IP do seu celular na tela '
                      'anterior ou peça para digitarem manualmente.'
                : 'No app: Entrar na sala → escanear. '
                      'Manual: IP $_hostIp, código ${room.code}',
            data: joinUrl(
              host: _hostIp.isEmpty ? '0.0.0.0' : _hostIp,
              code: room.code,
            ),
          ),
          const SizedBox(height: 18),
          LobbyView(
            lobby: room.lobbyJson(),
            myPlayerId: room.host.id,
            isHost: true,
            onStart: () {
              final result = server.startGame();
              if (!result.ok && mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(result.errorMessage!)));
              }
              setState(() {});
            },
          ),
        ] else
          buildRoomGameView(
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

class _InstallPageNotice extends StatelessWidget {
  const _InstallPageNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: TurmoraColors.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: TurmoraColors.yellow.withValues(alpha: 0.5)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.public, color: TurmoraColors.yellow),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Página de instalação',
                  style: TextStyle(
                    color: TurmoraColors.paper,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            'A página própria de instalação já está preparada. O QR será exibido assim que o endereço público do site for configurado. Nenhum QR de instalação apontará para o GitHub.',
            style: TextStyle(
              color: TurmoraColors.muted,
              height: 1.4,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _QrCard extends StatelessWidget {
  const _QrCard({
    required this.title,
    required this.subtitle,
    required this.data,
  });

  final String title;
  final String subtitle;
  final String data;

  @override
  Widget build(BuildContext context) {
    return TurmoraPanel(
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(
              color: TurmoraColors.paper,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(19),
            ),
            child: QrImageView(
              data: data,
              version: QrVersions.auto,
              size: 190,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: TurmoraColors.muted,
              fontSize: 13,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
