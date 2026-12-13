/// Tela do convidado: entra na sala escaneando o QR code do anfitrião
/// ou digitando IP + código, e acompanha o lobby até a partida começar.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../multiplayer/guest_client.dart';
import '../multiplayer/protocol.dart';
import 'complete_frase_screen.dart';
import 'lobby_screen.dart';
import 'theme.dart';

class JoinRoomScreen extends StatefulWidget {
  const JoinRoomScreen({super.key});

  @override
  State<JoinRoomScreen> createState() => _JoinRoomScreenState();
}

class _JoinRoomScreenState extends State<JoinRoomScreen> {
  final _nameController = TextEditingController();
  final _ipController = TextEditingController();
  final _codeController = TextEditingController();

  GuestClient? _client;
  StreamSubscription<ProtocolMessage>? _messageSub;
  StreamSubscription<GuestConnection>? _connectionSub;
  GuestConnection _connection = GuestConnection.disconnected;
  Map<String, Object?>? _lobby;
  Map<String, Object?>? _view;
  String? _error;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _loadName();
  }

  Future<void> _loadName() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _nameController.text = prefs.getString('mp_nome') ?? '');
  }

  @override
  void dispose() {
    _messageSub?.cancel();
    _connectionSub?.cancel();
    _client?.leave();
    _nameController.dispose();
    _ipController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final target = await Navigator.of(context).push<JoinTarget>(
      MaterialPageRoute(builder: (_) => const _ScannerScreen()),
    );
    if (target == null || !mounted) return;
    _ipController.text = target.host;
    _codeController.text = target.code;
    await _connect(target);
  }

  Future<void> _connectManual() async {
    final host = _ipController.text.trim();
    final code = _codeController.text.trim().toUpperCase();
    if (host.isEmpty || code.isEmpty) {
      setState(() => _error = 'Digite o IP do anfitrião e o código da sala.');
      return;
    }
    await _connect(JoinTarget(host: host, port: multiplayerPort, code: code));
  }

  Future<void> _connect(JoinTarget target) async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Digite seu nome antes de entrar.');
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('mp_nome', name);
    final tokenKey = 'mp_token_${target.host}_${target.code}';
    final client = GuestClient(
      target: target,
      name: name,
      token: prefs.getString(tokenKey),
    );
    await _messageSub?.cancel();
    await _connectionSub?.cancel();
    _messageSub = client.messages.listen((message) async {
      if (!mounted) return;
      switch (message.type) {
        case MsgType.welcome:
          if (client.token != null) {
            await prefs.setString(tokenKey, client.token!);
          }
          setState(() => _error = null);
        case MsgType.lobby:
          setState(() => _lobby = message.fields);
        case MsgType.started:
          setState(() => _started = true);
        case MsgType.state:
          setState(() {
            _started = true;
            _view = message.mapField('view');
          });
        case MsgType.error:
          final text = message.stringField('message');
          setState(() => _error = text);
          if (_started && text != null && mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(text)));
          }
      }
    });
    _connectionSub = client.connection.listen((state) {
      if (!mounted) return;
      setState(() {
        _connection = state;
        if (state == GuestConnection.failed && _lobby == null) {
          _error =
              'Não consegui conectar. Confira se você está no mesmo Wi-Fi '
              'do anfitrião e se o IP e o código estão certos.';
        }
      });
    });
    setState(() {
      _client = client;
      _error = null;
      _lobby = null;
      _view = null;
      _started = false;
    });
    await client.connect();
  }

  @override
  Widget build(BuildContext context) {
    final client = _client;
    final inRoom = client != null && _lobby != null;
    return Scaffold(
      body: MansaoBackground(
        child: Column(
          children: [
            FloatingTopBar(
              leading: const GlassPill(
                label: 'Entrar na sala',
                icon: Icons.meeting_room,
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
                child: !inRoom
                    ? _buildEntry()
                    : _started && _view != null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_connection == GuestConnection.disconnected)
                            _reconnectCard(client),
                          buildRoomGameView(
                            view: _view!,
                            isHost: false,
                            onAction: client.sendAction,
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const TitleText('Você entrou!', size: 28),
                          const SizedBox(height: 6),
                          const BodyText(
                            'Espere o anfitrião começar a partida.',
                            muted: true,
                            size: 15,
                          ),
                          const SizedBox(height: 16),
                          if (_connection == GuestConnection.disconnected)
                            _reconnectCard(client),
                          LobbyView(
                            lobby: _lobby!,
                            myPlayerId: client.playerId,
                            isHost: false,
                            onReadyChanged: client.setReady,
                          ),
                          const SizedBox(height: 14),
                          GhostButton(
                            label: 'Sair da sala',
                            icon: Icons.logout,
                            onPressed: () async {
                              await client.leave();
                              if (!mounted) return;
                              setState(() {
                                _client = null;
                                _lobby = null;
                              });
                            },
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

  Widget _reconnectCard(GuestClient client) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BodyText(
              'Conexão caiu. Você continua na sala: reconecte para voltar '
              'como o mesmo jogador.',
              size: 14.5,
            ),
            const SizedBox(height: 10),
            PrimaryButton(
              label: 'Reconectar',
              icon: Icons.refresh,
              onPressed: () => client.reconnect(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEntry() {
    final connecting = _connection == GuestConnection.connecting;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const TitleText('Entrar na sala', size: 30),
        const SizedBox(height: 8),
        const BodyText(
          'Escaneie o QR code do anfitrião ou digite o IP e o código da '
          'sala. Todos precisam estar na mesma rede Wi-Fi.',
          muted: true,
          size: 15,
        ),
        const SizedBox(height: 20),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionLabel('Seu nome', icon: Icons.person),
              const SizedBox(height: 10),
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
              PrimaryButton(
                label: 'Escanear QR code do anfitrião',
                icon: Icons.qr_code_scanner,
                onPressed: connecting ? null : _scan,
              ),
              const SizedBox(height: 18),
              const SectionLabel('Ou digite manualmente', icon: Icons.keyboard),
              const SizedBox(height: 10),
              TextField(
                controller: _ipController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: 'IP do anfitrião (ex.: 192.168.0.10)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _codeController,
                maxLength: 6,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  hintText: 'Código da sala (ex.: ABCD)',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 14),
              GhostButton(
                label: connecting ? 'Conectando…' : 'Entrar com IP e código',
                icon: Icons.login,
                onPressed: connecting ? null : _connectManual,
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 14),
          BodyText(_error!, size: 14.5),
        ],
      ],
    );
  }
}

/// Leitor de QR code da sala.
class _ScannerScreen extends StatefulWidget {
  const _ScannerScreen();

  @override
  State<_ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<_ScannerScreen> {
  final _controller = MobileScannerController();
  bool _done = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: (capture) {
              if (_done) return;
              for (final barcode in capture.barcodes) {
                final raw = barcode.rawValue;
                if (raw == null) continue;
                final target = parseJoinTarget(raw);
                if (target != null) {
                  _done = true;
                  Navigator.of(context).pop(target);
                  return;
                }
              }
            },
            errorBuilder: (context, error) => ColoredBox(
              color: MansaoColors.background,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: BodyText(
                    'Não consegui abrir a câmera. Permita o acesso à câmera '
                    'ou volte e digite o IP e o código manualmente.',
                    size: 15,
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: GlassPill(
                  label: 'Aponte para o QR code da sala',
                  icon: Icons.qr_code_scanner,
                  accent: true,
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: GhostButton(
                  label: 'Cancelar',
                  icon: Icons.close,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
