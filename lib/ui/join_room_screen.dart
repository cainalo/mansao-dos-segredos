/// Tela do convidado: entra na sala escaneando o QR code do anfitrião
/// ou digitando IP + código, e acompanha o lobby até a partida começar.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/ambiente_noite.dart';
import '../multiplayer/guest_client.dart';
import '../multiplayer/protocol.dart';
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

class JoinRoomScreen extends StatefulWidget {
  const JoinRoomScreen({super.key, this.onNoiteAtualizada, this.aoTocarSom});

  /// Avisa a integração a cada estado do ambiente da noite
  /// (registrar ranking/moedas no fim, uma vez só).
  final void Function(AmbienteNoite ambiente, String meuId)? onNoiteAtualizada;

  final void Function()? aoTocarSom;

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

  /// Ambiente da noite: estado autoritativo vindo do anfitrião.
  AmbienteNoite? _ambiente;

  /// Perfil salvo do convidado (personagem, cor e apelido).
  PlayerProfile _profile = const PlayerProfile();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await carregarPerfilLocal();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _nameController.text = profile.nome;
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

  void _aplicarAmbiente(Map<String, Object?>? json, GuestClient client) {
    if (json == null) return;
    final ambiente = AmbienteNoite.fromJson(json);
    if (ambiente == null) return;
    setState(() {
      _ambiente = ambiente;
      // Voltou do jogo para a noite: limpa a partida da tela.
      if (ambiente.fase != FaseAmbiente.jogando) {
        _view = null;
        _started = false;
      }
    });
    final meuId = client.playerId;
    if (meuId != null) widget.onNoiteAtualizada?.call(ambiente, meuId);
  }

  Future<void> _montarPersonagemAmbiente(GuestClient client) async {
    await _personalizar();
    if (!mounted) return;
    client.atualizarPersonagem(
      nome: _profile.nome,
      avatarId: _profile.avatarId,
      corId: _profile.corId,
      estilo: _profile.estilo.encode(),
    );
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
    final target = await Navigator.of(context)
        .push<JoinTarget>(turmoraRoute<JoinTarget>(const _ScannerScreen()));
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
    // Nome editado aqui também atualiza o perfil salvo.
    _profile = _profile.copyWith(nome: name);
    await _profile.save();
    final prefs = await SharedPreferences.getInstance();
    final tokenKey = 'mp_token_${target.host}_${target.code}';
    final client = GuestClient(
      target: target,
      name: name,
      token: prefs.getString(tokenKey),
      avatarId: _profile.avatarId,
      corId: _profile.corId,
      estilo: _profile.estilo.encode(),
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
          if (message.fields['isAmbiente'] == true) {
            _aplicarAmbiente(message.mapField('ambiente'), client);
          }
        case MsgType.ambienteEstado:
          _aplicarAmbiente(message.mapField('ambiente'), client);
        case MsgType.ambienteIniciarJogo:
          setState(() {
            _started = true;
            _view = null;
          });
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
          if ((_started || _ambiente != null) && text != null && mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(text)));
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
      _ambiente = null;
    });
    await client.connect();
  }

  @override
  Widget build(BuildContext context) {
    final client = _client;
    final inRoom = client != null && _lobby != null;
    // Ambiente da noite entre jogos: votação/fila/placar em tela
    // inteira, estado vindo do anfitrião.
    final ambiente = _ambiente;
    if (client != null &&
        ambiente != null &&
        client.playerId != null &&
        ambiente.fase != FaseAmbiente.jogando) {
      return Theme(
        data: turmoraTheme(),
        child: AmbienteNoiteScreen(
          ambiente: ambiente,
          jogadorLocalId: client.playerId!,
          onVoltar: () => Navigator.of(context).pop(),
          onMontarPersonagem: () => _montarPersonagemAmbiente(client),
          onAcao: (acao) {
            final campos = Map<String, Object?>.of(acao)..remove('acao');
            client.sendAmbienteAction('${acao['acao']}', campos);
          },
          avisoConexao: _connection == GuestConnection.disconnected
              ? 'A conexão caiu. Seu lugar na noite continua reservado.'
              : null,
          onReconectar: () => client.reconnect(),
          aoTocarSom: widget.aoTocarSom,
        ),
      );
    }
    // Partida em tela inteira: sem cabeçalho, padding nem moldura —
    // só o jogo, um X discreto e, se cair, o aviso de reconexão.
    if (client != null && _started && _view != null) {
      return Theme(
        data: turmoraTheme(),
        child: Scaffold(
          backgroundColor: TurmoraColors.background,
          body: Stack(
            children: [
              Positioned.fill(
                child: _gameView(
                  view: _view!,
                  isHost: false,
                  topInset: 56,
                  onAction: client.sendAction,
                ),
              ),
              if (_connection == GuestConnection.disconnected)
                Positioned(
                  top: 56,
                  left: 16,
                  right: 16,
                  child: _reconnectCard(client),
                ),
              if (_ambiente != null &&
                  (_view?['fase'] == 'podio' ||
                      _view?['fase'] == 'final' ||
                      _view?['encerrado'] == true))
                SafeArea(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: TurmoraColors.paper,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: TurmoraColors.ink,
                            width: 2,
                          ),
                        ),
                        child: const Text(
                          'O anfitrião volta todo mundo ao ambiente',
                          style: TextStyle(
                            color: TurmoraColors.ink,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                          ),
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
                        icon: const Icon(
                          Icons.close,
                          color: TurmoraColors.paper,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 26),
                  child: TurmoraAnimatedSwap(
                    child: !inRoom
                        ? KeyedSubtree(
                            key: const ValueKey<String>('entrada'),
                            child: _buildEntry(),
                          )
                        : _started && _view != null
                        ? KeyedSubtree(
                            key: const ValueKey<String>('partida'),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (_connection == GuestConnection.disconnected)
                                  _reconnectCard(client),
                                _gameView(
                                  view: _view!,
                                  isHost: false,
                                  onAction: client.sendAction,
                                ),
                              ],
                            ),
                          )
                        : KeyedSubtree(
                            key: const ValueKey<String>('lobby'),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: _lobbyChildren(client),
                            ),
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

  List<Widget> _lobbyChildren(GuestClient client) {
    return [
      const Text(
        'Você entrou!',
        style: TextStyle(
          color: TurmoraColors.paper,
          fontWeight: FontWeight.w900,
          fontSize: 27,
        ),
      ),
      const SizedBox(height: 7),
      const Text(
        'Espere o anfitrião começar a partida.',
        style: TextStyle(color: TurmoraColors.muted, fontSize: 14),
      ),
      const SizedBox(height: 16),
      if (_connection == GuestConnection.disconnected) _reconnectCard(client),
      LobbyView(
        lobby: _lobby!,
        myPlayerId: client.playerId,
        isHost: false,
        onReadyChanged: client.setReady,
      ),
      if (_lobby!['gameId'] == 'stop' && _lobby!['extraJogo'] is Map) ...[
        const SizedBox(height: 18),
        StopLobbyCategorias(
          view: (_lobby!['extraJogo'] as Map).cast<String, Object?>(),
          isHost: false,
          onAction: client.sendAction,
        ),
      ],
      const SizedBox(height: 14),
      TurmoraOutlineButton(
        label: 'Sair da sala',
        icon: Icons.logout,
        onPressed: () async {
          await client.leave();
          if (!mounted) return;
          setState(() {
            _client = null;
            _lobby = null;
            _ambiente = null;
            _view = null;
            _started = false;
          });
        },
      ),
    ];
  }

  Widget _reconnectCard(GuestClient client) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TurmoraPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'A conexão caiu. Seu lugar continua reservado na sala.',
              style: TextStyle(color: TurmoraColors.muted, height: 1.4),
            ),
            const SizedBox(height: 12),
            TurmoraActionButton(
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
        const SizedBox(height: 12),
        const Text(
          'Entrar na sala',
          style: TextStyle(
            color: TurmoraColors.paper,
            fontSize: 30,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Escaneie o QR code exibido no celular do anfitrião. Todos precisam estar na mesma rede Wi-Fi.',
          style: TextStyle(
            color: TurmoraColors.muted,
            height: 1.45,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 20),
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
                textCapitalization: TextCapitalization.words,
                maxLength: 24,
                decoration: const InputDecoration(
                  hintText: 'Como seus amigos vão te ver',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 14),
              TurmoraActionButton(
                label: connecting ? 'Conectando…' : 'Escanear QR do anfitrião',
                icon: Icons.qr_code_scanner,
                onPressed: connecting ? null : _scan,
              ),
              const SizedBox(height: 20),
              const Text(
                'Ou digite manualmente',
                style: TextStyle(
                  color: TurmoraColors.yellow,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 9),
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
              TurmoraOutlineButton(
                label: connecting ? 'Conectando…' : 'Entrar com IP e código',
                icon: Icons.login,
                onPressed: connecting ? null : _connectManual,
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
              color: TurmoraColors.background,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: const Text(
                    'Não consegui abrir a câmera. Permita o acesso à câmera ou volte e digite o IP e o código manualmente.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: TurmoraColors.paper, height: 1.45),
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
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: TurmoraColors.mint.withValues(alpha: 0.7),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.qr_code_scanner,
                        size: 17,
                        color: TurmoraColors.mint,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Aponte para o QR code da sala',
                        style: TextStyle(
                          color: TurmoraColors.paper,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: IgnorePointer(
              child: Container(
                width: 248,
                height: 248,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: TurmoraColors.mint.withValues(alpha: 0.85),
                    width: 2.5,
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: TurmoraOutlineButton(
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
