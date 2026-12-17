/// Personalização do jogador da Turmora: personagem, cor e apelido.
///
/// Catálogo desenhado em código ([CustomPaint], sem emoji como ícone):
/// 12 personagens com acessórios próprios e 9 cores. O perfil
/// ([PlayerProfile]) é salvo no aparelho e vale para anfitrião e
/// convidado, partida após partida.
///
/// Contrato consumido pelas outras telas (lobby, respostas reveladas,
/// pódio): cada jogador carrega `avatarId` e `corId` (Strings) na visão
/// do jogo e no lobby. Para desenhar, basta:
///
/// ```dart
/// PlayerAvatar(avatarId: jogador['avatarId'] as String? ?? '',
///              corId: jogador['corId'] as String? ?? '', size: 44)
/// ```
///
/// Ids desconhecidos (cliente mais novo, dado antigo) caem nos padrões
/// [defaultAvatarId]/[defaultCorId] via [normalizeAvatarId]/
/// [normalizeCorId] — nunca quebram a tela.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../multiplayer/protocol.dart' show defaultAvatarId, defaultCorId;
import 'brand.dart';

export '../multiplayer/protocol.dart' show defaultAvatarId, defaultCorId;

/// Um personagem do catálogo.
class PlayerAvatarOption {
  const PlayerAvatarOption({required this.id, required this.name});

  final String id;
  final String name;
}

/// Uma cor do catálogo (fundo do distintivo e acessório do personagem).
class PlayerColorOption {
  const PlayerColorOption({
    required this.id,
    required this.name,
    required this.color,
  });

  final String id;
  final String name;
  final Color color;
}

/// Personagens disponíveis, na ordem da grade de escolha.
const List<PlayerAvatarOption> playerAvatarOptions = [
  PlayerAvatarOption(id: 'raposa', name: 'Raposa'),
  PlayerAvatarOption(id: 'coruja', name: 'Coruja'),
  PlayerAvatarOption(id: 'gato', name: 'Gato'),
  PlayerAvatarOption(id: 'panda', name: 'Panda'),
  PlayerAvatarOption(id: 'sapo', name: 'Sapo'),
  PlayerAvatarOption(id: 'robo', name: 'Robô'),
  PlayerAvatarOption(id: 'astronauta', name: 'Astronauta'),
  PlayerAvatarOption(id: 'pirata', name: 'Pirata'),
  PlayerAvatarOption(id: 'mago', name: 'Mago'),
  PlayerAvatarOption(id: 'chef', name: 'Chef'),
  PlayerAvatarOption(id: 'fantasma', name: 'Fantasma'),
  PlayerAvatarOption(id: 'estrela', name: 'Estrela'),
];

/// Cores disponíveis, na ordem da fileira de escolha.
const List<PlayerColorOption> playerColorOptions = [
  PlayerColorOption(id: 'amarelo', name: 'Amarelo', color: Color(0xFFFFC83D)),
  PlayerColorOption(id: 'coral', name: 'Coral', color: Color(0xFFFF586F)),
  PlayerColorOption(id: 'rosa', name: 'Rosa', color: Color(0xFFFF7AC6)),
  PlayerColorOption(id: 'roxo', name: 'Roxo', color: Color(0xFF9B6BFF)),
  PlayerColorOption(id: 'azul', name: 'Azul', color: Color(0xFF3196FF)),
  PlayerColorOption(id: 'turquesa', name: 'Turquesa', color: Color(0xFF2ED3C6)),
  PlayerColorOption(id: 'verde', name: 'Verde', color: Color(0xFF53D6B0)),
  PlayerColorOption(id: 'laranja', name: 'Laranja', color: Color(0xFFFF8A3D)),
  PlayerColorOption(id: 'vermelho', name: 'Vermelho', color: Color(0xFFE63B4E)),
];

/// Id válido do catálogo, ou o padrão para vazio/desconhecido.
String normalizeAvatarId(String? avatarId) {
  final id = avatarId?.trim().toLowerCase() ?? '';
  for (final option in playerAvatarOptions) {
    if (option.id == id) return id;
  }
  return defaultAvatarId;
}

/// Id válido do catálogo, ou o padrão para vazio/desconhecido.
String normalizeCorId(String? corId) {
  final id = corId?.trim().toLowerCase() ?? '';
  for (final option in playerColorOptions) {
    if (option.id == id) return id;
  }
  return defaultCorId;
}

/// Opção do personagem (já normalizada).
PlayerAvatarOption avatarOption(String? avatarId) {
  final id = normalizeAvatarId(avatarId);
  return playerAvatarOptions.firstWhere((option) => option.id == id);
}

/// Opção da cor (já normalizada).
PlayerColorOption colorOption(String? corId) {
  final id = normalizeCorId(corId);
  return playerColorOptions.firstWhere((option) => option.id == id);
}

/// A cor em si, para anéis, bordas e destaques ao redor do avatar.
Color corDoJogador(String? corId) => colorOption(corId).color;

/// Perfil salvo do jogador neste aparelho: apelido, personagem e cor.
class PlayerProfile {
  const PlayerProfile({
    this.nome = '',
    this.avatarId = defaultAvatarId,
    this.corId = defaultCorId,
  });

  /// Apelido exibido na sala (pode estar vazio antes da primeira escolha).
  final String nome;
  final String avatarId;
  final String corId;

  static const String nomeKey = 'turmora_perfil_nome';
  static const String avatarKey = 'turmora_perfil_avatar';
  static const String corKey = 'turmora_perfil_cor';

  /// Chave antiga do nome (pré-personalização), lida como reserva e
  /// mantida em sincronia para telas antigas continuarem vendo o nome.
  static const String legacyNomeKey = 'mp_nome';

  PlayerProfile copyWith({String? nome, String? avatarId, String? corId}) {
    return PlayerProfile(
      nome: nome ?? this.nome,
      avatarId: normalizeAvatarId(avatarId ?? this.avatarId),
      corId: normalizeCorId(corId ?? this.corId),
    );
  }

  /// Carrega o perfil salvo; sem nada salvo, devolve os padrões.
  static Future<PlayerProfile> load() async {
    final prefs = await SharedPreferences.getInstance();
    return PlayerProfile(
      nome: prefs.getString(nomeKey) ?? prefs.getString(legacyNomeKey) ?? '',
      avatarId: normalizeAvatarId(prefs.getString(avatarKey)),
      corId: normalizeCorId(prefs.getString(corKey)),
    );
  }

  /// Salva o perfil para as próximas partidas.
  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(nomeKey, nome.trim());
    await prefs.setString(avatarKey, normalizeAvatarId(avatarId));
    await prefs.setString(corKey, normalizeCorId(corId));
    await prefs.setString(legacyNomeKey, nome.trim());
  }

  @override
  bool operator ==(Object other) =>
      other is PlayerProfile &&
      other.nome == nome &&
      other.avatarId == avatarId &&
      other.corId == corId;

  @override
  int get hashCode => Object.hash(nome, avatarId, corId);

  @override
  String toString() => 'PlayerProfile($nome, $avatarId, $corId)';
}

/// Distintivo do personagem: círculo na cor do jogador com o rosto
/// desenhado em código. Ids desconhecidos viram o padrão.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({
    super.key,
    required this.avatarId,
    required this.corId,
    this.size = 48,
  });

  final String avatarId;
  final String corId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final avatar = avatarOption(avatarId);
    final cor = colorOption(corId);
    return Semantics(
      image: true,
      label: 'Personagem ${avatar.name}, cor ${cor.name}',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _PlayerAvatarPainter(avatarId: avatar.id, cor: cor.color),
        ),
      ),
    );
  }
}

/// Cartão tocável do perfil atual (home, criar sala, entrar na sala):
/// personagem, apelido e convite para personalizar.
class PlayerProfileCard extends StatelessWidget {
  const PlayerProfileCard({
    super.key,
    required this.profile,
    required this.onTap,
  });

  final PlayerProfile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nome = profile.nome.trim();
    final cor = corDoJogador(profile.corId);
    return Semantics(
      button: true,
      label: nome.isEmpty
          ? 'Escolher seu personagem'
          : 'Seu personagem: ${avatarOption(profile.avatarId).name}, '
                'apelido $nome. Toque para personalizar',
      child: Material(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: cor.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                PlayerAvatar(
                  avatarId: profile.avatarId,
                  corId: profile.corId,
                  size: 52,
                ),
                const SizedBox(width: 12),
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
                      const SizedBox(height: 2),
                      Text(
                        nome.isEmpty ? 'Escolha como a turma vai te ver' : nome,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: TurmoraColors.paper,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        '${avatarOption(profile.avatarId).name} · '
                        '${colorOption(profile.corId).name}',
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
                    color: cor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: cor.withValues(alpha: 0.55)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.palette_rounded, size: 13, color: cor),
                      const SizedBox(width: 5),
                      Text(
                        'Personalizar',
                        style: TextStyle(
                          color: cor,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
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
    );
  }
}

/// Escolha de perfil: prévia grande, apelido, grade de personagens e
/// cores. Salva a cada escolha e avisa [onChanged].
class PlayerProfilePicker extends StatefulWidget {
  const PlayerProfilePicker({super.key, required this.initial, this.onChanged});

  final PlayerProfile initial;
  final ValueChanged<PlayerProfile>? onChanged;

  @override
  State<PlayerProfilePicker> createState() => _PlayerProfilePickerState();
}

class _PlayerProfilePickerState extends State<PlayerProfilePicker> {
  late PlayerProfile _profile;
  late final TextEditingController _nomeController;

  @override
  void initState() {
    super.initState();
    _profile = widget.initial;
    _nomeController = TextEditingController(text: widget.initial.nome);
  }

  @override
  void dispose() {
    _nomeController.dispose();
    super.dispose();
  }

  void _update(PlayerProfile profile) {
    setState(() => _profile = profile);
    profile.save();
    widget.onChanged?.call(profile);
  }

  @override
  Widget build(BuildContext context) {
    final cor = corDoJogador(_profile.corId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Prévia grande: é assim que a turma vai ver o jogador.
        Center(
          child: Column(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: Tween<double>(begin: 0.82, end: 1).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutBack,
                    ),
                  ),
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: PlayerAvatar(
                  key: ValueKey<String>(
                    '${_profile.avatarId}-${_profile.corId}',
                  ),
                  avatarId: _profile.avatarId,
                  corId: _profile.corId,
                  size: 104,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _profile.nome.trim().isEmpty
                    ? avatarOption(_profile.avatarId).name
                    : _profile.nome.trim(),
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                '${avatarOption(_profile.avatarId).name} · '
                '${colorOption(_profile.corId).name}',
                style: const TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const _PickerLabel(text: 'Seu apelido'),
        const SizedBox(height: 8),
        TextField(
          controller: _nomeController,
          maxLength: 24,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            hintText: 'Como a turma vai te ver',
            counterText: '',
          ),
          onChanged: (value) => _update(_profile.copyWith(nome: value)),
        ),
        const SizedBox(height: 18),
        const _PickerLabel(text: 'Personagem'),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: playerAvatarOptions.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.82,
          ),
          itemBuilder: (context, index) {
            final option = playerAvatarOptions[index];
            final selected = option.id == _profile.avatarId;
            return Semantics(
              button: true,
              selected: selected,
              label: 'Personagem ${option.name}',
              child: GestureDetector(
                onTap: () => _update(_profile.copyWith(avatarId: option.id)),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  decoration: BoxDecoration(
                    color: selected
                        ? cor.withValues(alpha: 0.16)
                        : Colors.white.withValues(alpha: 0.045),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected
                          ? cor
                          : Colors.white.withValues(alpha: 0.08),
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      PlayerAvatar(
                        avatarId: option.id,
                        corId: _profile.corId,
                        size: 46,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        option.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: selected
                              ? TurmoraColors.paper
                              : TurmoraColors.muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 18),
        const _PickerLabel(text: 'Cor'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final option in playerColorOptions)
              Semantics(
                button: true,
                selected: option.id == _profile.corId,
                label: 'Cor ${option.name}',
                child: GestureDetector(
                  onTap: () => _update(_profile.copyWith(corId: option.id)),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: option.color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: option.id == _profile.corId
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.18),
                        width: option.id == _profile.corId ? 3 : 1,
                      ),
                      boxShadow: option.id == _profile.corId
                          ? [
                              BoxShadow(
                                color: option.color.withValues(alpha: 0.55),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: option.id == _profile.corId
                        ? const Icon(
                            Icons.check_rounded,
                            color: TurmoraColors.ink,
                            size: 20,
                          )
                        : null,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _PickerLabel extends StatelessWidget {
  const _PickerLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: TurmoraColors.yellow,
        fontSize: 12,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.4,
      ),
    );
  }
}

/// Abre a escolha de perfil em folha inferior e devolve o perfil
/// escolhido (já salvo). `null` se a pessoa fechar sem tocar em nada
/// novo — na prática o perfil atual, pois cada toque salva na hora.
Future<PlayerProfile?> showPlayerProfileSheet(
  BuildContext context, {
  required PlayerProfile initial,
}) {
  var current = initial;
  return showModalBottomSheet<PlayerProfile>(
    context: context,
    isScrollControlled: true,
    backgroundColor: TurmoraColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.88,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Seu personagem',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Vale para todas as partidas, no lobby e no pódio.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: TurmoraColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 18),
                PlayerProfilePicker(
                  initial: initial,
                  onChanged: (profile) => current = profile,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(sheetContext).pop(current),
                    icon: const Icon(Icons.check_rounded),
                    label: const Text(
                      'Pronto',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: TurmoraColors.yellow,
                      foregroundColor: TurmoraColors.ink,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

// ---------------------------------------------------------------------------
// Arte dos personagens (CustomPaint, espaço de desenho 100×100).
// ---------------------------------------------------------------------------

class _PlayerAvatarPainter extends CustomPainter {
  const _PlayerAvatarPainter({required this.avatarId, required this.cor});

  final String avatarId;
  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 100;
    canvas.save();
    canvas.scale(scale);
    // Distintivo: círculo na cor do jogador, com brilho no topo.
    final badge = Rect.fromCircle(center: const Offset(50, 50), radius: 49);
    canvas.drawCircle(
      const Offset(50, 50),
      49,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_lighten(cor, 0.22), cor, _darken(cor, 0.18)],
        ).createShader(badge),
    );
    canvas.clipPath(
      Path()
        ..addOval(Rect.fromCircle(center: const Offset(50, 50), radius: 49)),
    );
    // Confetes discretos do palco ao fundo.
    final confetti = Paint()..color = Colors.white.withValues(alpha: 0.20);
    for (final dot in const [
      Offset(16, 24),
      Offset(84, 20),
      Offset(12, 62),
      Offset(88, 66),
      Offset(26, 12),
      Offset(72, 88),
    ]) {
      canvas.drawCircle(dot, 2.2, confetti);
    }
    switch (avatarId) {
      case 'coruja':
        _coruja(canvas);
      case 'gato':
        _gato(canvas);
      case 'panda':
        _panda(canvas);
      case 'sapo':
        _sapo(canvas);
      case 'robo':
        _robo(canvas);
      case 'astronauta':
        _astronauta(canvas);
      case 'pirata':
        _pirata(canvas);
      case 'mago':
        _mago(canvas);
      case 'chef':
        _chef(canvas);
      case 'fantasma':
        _fantasma(canvas);
      case 'estrela':
        _estrela(canvas);
      default:
        _raposa(canvas);
    }
    canvas.restore();
    // Anel fino para o distintivo não sumir em fundos da mesma cor.
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.shortestSide / 2 - 0.75,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(_PlayerAvatarPainter old) =>
      old.avatarId != avatarId || old.cor != cor;

  // --- peças reutilizáveis -------------------------------------------------

  Paint _fill(Color color) => Paint()..color = color;

  void _circle(Canvas c, double x, double y, double r, Color color) =>
      c.drawCircle(Offset(x, y), r, _fill(color));

  void _ellipse(
    Canvas c,
    double x,
    double y,
    double w,
    double h,
    Color color,
  ) => c.drawOval(
    Rect.fromCenter(center: Offset(x, y), width: w, height: h),
    _fill(color),
  );

  void _rrect(
    Canvas c,
    double x,
    double y,
    double w,
    double h,
    double radius,
    Color color,
  ) => c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(x, y), width: w, height: h),
      Radius.circular(radius),
    ),
    _fill(color),
  );

  void _poly(Canvas c, List<Offset> points, Color color) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    path.close();
    c.drawPath(path, _fill(color));
  }

  /// Olho redondo com brilho.
  void _eye(Canvas c, double x, double y, double r, {Color iris = _ink}) {
    _circle(c, x, y, r, Colors.white);
    _circle(c, x, y + r * 0.08, r * 0.58, iris);
    _circle(c, x - r * 0.2, y - r * 0.22, r * 0.2, Colors.white);
  }

  /// Olho de pontinho (personagens minimalistas).
  void _dotEye(Canvas c, double x, double y, double r) {
    _circle(c, x, y, r, _ink);
    _circle(c, x - r * 0.32, y - r * 0.32, r * 0.34, Colors.white);
  }

  void _smile(Canvas c, double x, double y, double w, {Color color = _ink}) {
    c.drawArc(
      Rect.fromCenter(center: Offset(x, y), width: w, height: w * 0.72),
      0.25 * math.pi,
      0.5 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  void _cheeks(Canvas c, double y, {double spread = 17}) {
    final paint = _fill(const Color(0xFFFF8FA3).withValues(alpha: 0.65));
    c.drawOval(
      Rect.fromCenter(center: Offset(50 - spread, y), width: 11, height: 6.5),
      paint,
    );
    c.drawOval(
      Rect.fromCenter(center: Offset(50 + spread, y), width: 11, height: 6.5),
      paint,
    );
  }

  /// Cachecol/roupa na cor do jogador, na base do distintivo.
  void _scarf(Canvas c) {
    _ellipse(c, 50, 104, 74, 34, _darken(cor, 0.12));
    _rrect(c, 50, 88, 34, 9, 4.5, _darken(cor, 0.28));
  }

  static const Color _ink = Color(0xFF2A2140);
  static const Color _cream = Color(0xFFFFF3E0);
  static const Color _skin = Color(0xFFF2B98A);
  static const Color _skinDark = Color(0xFFC97E4E);

  Color _lighten(Color color, double amount) =>
      Color.lerp(color, Colors.white, amount)!;

  Color _darken(Color color, double amount) =>
      Color.lerp(color, Colors.black, amount)!;

  // --- personagens ---------------------------------------------------------

  void _raposa(Canvas c) {
    const fur = Color(0xFFF07D2B);
    // Orelhas pontudas com ponta escura.
    _poly(c, const [Offset(26, 38), Offset(24, 12), Offset(44, 26)], fur);
    _poly(c, const [Offset(74, 38), Offset(76, 12), Offset(56, 26)], fur);
    _poly(c, const [Offset(29, 32), Offset(28, 19), Offset(39, 26)], _ink);
    _poly(c, const [Offset(71, 32), Offset(72, 19), Offset(61, 26)], _ink);
    _ellipse(c, 50, 56, 56, 52, fur);
    // Focinho claro em V.
    _poly(c, const [Offset(28, 58), Offset(72, 58), Offset(50, 84)], _cream);
    _eye(c, 39, 50, 4.6);
    _eye(c, 61, 50, 4.6);
    _ellipse(c, 50, 68, 10, 7, _ink);
    _smile(c, 50, 70, 13);
    _scarf(c);
  }

  void _coruja(Canvas c) {
    const feathers = Color(0xFF8A5A3B);
    const belly = Color(0xFFE8C39A);
    _poly(c, const [Offset(28, 30), Offset(26, 14), Offset(42, 24)], feathers);
    _poly(c, const [Offset(72, 30), Offset(74, 14), Offset(58, 24)], feathers);
    _ellipse(c, 50, 57, 58, 62, feathers);
    _ellipse(c, 50, 72, 36, 34, belly);
    // Discos faciais e olhos enormes.
    _circle(c, 38, 48, 13, _cream);
    _circle(c, 62, 48, 13, _cream);
    _eye(c, 38, 48, 7.5, iris: const Color(0xFF5B3A1E));
    _eye(c, 62, 48, 7.5, iris: const Color(0xFF5B3A1E));
    _poly(c, const [
      Offset(44, 58),
      Offset(56, 58),
      Offset(50, 66),
    ], const Color(0xFFF5A623));
    // Gravata-borboleta na cor do jogador.
    _poly(c, const [Offset(50, 84), Offset(38, 78), Offset(38, 90)], cor);
    _poly(c, const [Offset(50, 84), Offset(62, 78), Offset(62, 90)], cor);
    _circle(c, 50, 84, 3.4, _darken(cor, 0.25));
  }

  void _gato(Canvas c) {
    const fur = Color(0xFF6E6390);
    _poly(c, const [Offset(27, 40), Offset(25, 15), Offset(45, 27)], fur);
    _poly(c, const [Offset(73, 40), Offset(75, 15), Offset(55, 27)], fur);
    _poly(c, const [
      Offset(31, 34),
      Offset(30, 22),
      Offset(40, 28),
    ], const Color(0xFFFFB3C7));
    _poly(c, const [
      Offset(69, 34),
      Offset(70, 22),
      Offset(60, 28),
    ], const Color(0xFFFFB3C7));
    _ellipse(c, 50, 58, 58, 54, fur);
    // Listras da testa.
    final stripe = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = _darken(fur, 0.3);
    for (final x in const [42.0, 50.0, 58.0]) {
      c.drawLine(Offset(x, 33), Offset(x, 40), stripe);
    }
    _eye(c, 39, 55, 5, iris: const Color(0xFF2E7D5B));
    _eye(c, 61, 55, 5, iris: const Color(0xFF2E7D5B));
    _poly(c, const [
      Offset(46, 65),
      Offset(54, 65),
      Offset(50, 69.5),
    ], const Color(0xFFFF8FA3));
    _smile(c, 50, 68, 12);
    // Bigodes.
    final whisker = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.75);
    for (final dy in const [-3.0, 2.0]) {
      c.drawLine(Offset(30, 66 + dy), Offset(15, 63 + dy * 1.6), whisker);
      c.drawLine(Offset(70, 66 + dy), Offset(85, 63 + dy * 1.6), whisker);
    }
    // Coleira com guizo na cor do jogador.
    _rrect(c, 50, 86, 36, 8, 4, cor);
    _circle(c, 50, 92, 4.6, const Color(0xFFFFD65A));
  }

  void _panda(Canvas c) {
    _circle(c, 29, 30, 12, _ink);
    _circle(c, 71, 30, 12, _ink);
    _circle(c, 29, 30, 5.5, const Color(0xFF4A4266));
    _circle(c, 71, 30, 5.5, const Color(0xFF4A4266));
    _ellipse(c, 50, 58, 60, 56, Colors.white);
    // Manchas dos olhos inclinadas.
    c.save();
    c.translate(38, 54);
    c.rotate(-0.5);
    _ellipse(c, 0, 0, 15, 20, _ink);
    c.restore();
    c.save();
    c.translate(62, 54);
    c.rotate(0.5);
    _ellipse(c, 0, 0, 15, 20, _ink);
    c.restore();
    _circle(c, 38, 53, 3.4, Colors.white);
    _circle(c, 62, 53, 3.4, Colors.white);
    _dotEye(c, 38, 53, 2.2);
    _dotEye(c, 62, 53, 2.2);
    _ellipse(c, 50, 66, 9, 6.5, _ink);
    _smile(c, 50, 68, 13);
    _cheeks(c, 68, spread: 20);
    // Laço na cor do jogador.
    _poly(c, const [Offset(68, 24), Offset(56, 17), Offset(57, 31)], cor);
    _poly(c, const [Offset(68, 24), Offset(80, 17), Offset(79, 31)], cor);
    _circle(c, 68, 24, 3.6, _darken(cor, 0.25));
  }

  void _sapo(Canvas c) {
    const green = Color(0xFF4CAF50);
    const light = Color(0xFFD9F2C4);
    _ellipse(c, 50, 62, 62, 50, green);
    _ellipse(c, 50, 76, 38, 26, light);
    // Olhos saltados no topo.
    _circle(c, 34, 36, 11, green);
    _circle(c, 66, 36, 11, green);
    _eye(c, 34, 35, 7.5);
    _eye(c, 66, 35, 7.5);
    // Sorriso largo de sapo.
    c.drawArc(
      Rect.fromCenter(center: const Offset(50, 58), width: 40, height: 26),
      0.18 * math.pi,
      0.64 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = _ink,
    );
    _cheeks(c, 66, spread: 22);
    // Coroa na cor do jogador.
    _poly(c, const [
      Offset(40, 22),
      Offset(40, 11),
      Offset(46, 17),
      Offset(50, 9),
      Offset(54, 17),
      Offset(60, 11),
      Offset(60, 22),
    ], cor);
    _circle(c, 50, 17, 2.4, Colors.white.withValues(alpha: 0.85));
  }

  void _robo(Canvas c) {
    const metal = Color(0xFFB9C4D6);
    const darkMetal = Color(0xFF7E8CA6);
    // Antena com luz na cor do jogador.
    c.drawLine(
      const Offset(50, 26),
      const Offset(50, 14),
      Paint()
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = darkMetal,
    );
    _circle(c, 50, 11, 5.5, cor);
    _circle(c, 48.2, 9.2, 1.8, Colors.white);
    // Orelhas-botão.
    _rrect(c, 19, 54, 9, 18, 4, darkMetal);
    _rrect(c, 81, 54, 9, 18, 4, darkMetal);
    _rrect(c, 50, 56, 58, 56, 16, metal);
    // Tela do rosto.
    _rrect(c, 50, 54, 46, 38, 12, const Color(0xFF22304D));
    _circle(c, 39, 50, 5, cor);
    _circle(c, 61, 50, 5, cor);
    _circle(c, 37.5, 48.5, 1.6, Colors.white);
    _circle(c, 59.5, 48.5, 1.6, Colors.white);
    // Boca em grade de alto-falante.
    for (var i = 0; i < 4; i++) {
      _rrect(c, 41 + i * 6.0, 64, 3.4, 8, 1.7, _lighten(cor, 0.15));
    }
    _circle(c, 32, 78, 3, const Color(0xFFFF586F));
    _circle(c, 68, 78, 3, const Color(0xFF53D6B0));
  }

  void _astronauta(Canvas c) {
    // Traje na base, detalhes na cor do jogador.
    _ellipse(c, 50, 106, 70, 38, Colors.white);
    _rrect(c, 50, 92, 30, 10, 5, cor);
    // Capacete.
    _circle(c, 50, 52, 34, Colors.white);
    // Viseira.
    _ellipse(c, 50, 54, 52, 46, const Color(0xFF2B3A67));
    _ellipse(c, 50, 58, 40, 36, _skin);
    _dotEye(c, 42, 56, 3);
    _dotEye(c, 58, 56, 3);
    _smile(c, 50, 60, 14);
    _cheeks(c, 64, spread: 14);
    // Reflexo do vidro.
    c.drawArc(
      Rect.fromCenter(center: const Offset(50, 54), width: 46, height: 40),
      math.pi * 1.05,
      math.pi * 0.42,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.55),
    );
    _circle(c, 72, 34, 3, Colors.white.withValues(alpha: 0.8));
  }

  void _pirata(Canvas c) {
    // Barba.
    _ellipse(c, 50, 66, 52, 46, const Color(0xFF4A3226));
    _ellipse(c, 50, 52, 50, 46, _skin);
    // Bandana na cor do jogador, com nó lateral.
    c.drawArc(
      Rect.fromCenter(center: const Offset(50, 50), width: 54, height: 50),
      math.pi,
      math.pi,
      true,
      _fill(cor),
    );
    _rrect(c, 50, 38, 54, 10, 5, _darken(cor, 0.12));
    _poly(c, const [Offset(76, 40), Offset(88, 34), Offset(84, 50)], cor);
    _circle(c, 40, 32, 2.4, Colors.white.withValues(alpha: 0.8));
    _circle(c, 58, 29, 2.4, Colors.white.withValues(alpha: 0.8));
    // Tapa-olho.
    c.drawLine(
      const Offset(26, 44),
      const Offset(74, 58),
      Paint()
        ..strokeWidth = 3.4
        ..color = _ink,
    );
    _circle(c, 62, 55, 8.5, _ink);
    _eye(c, 38, 54, 4.4);
    // Sorriso no meio da barba + brinco dourado.
    _ellipse(c, 50, 68, 20, 13, _skin);
    _smile(c, 50, 66, 15);
    c.drawCircle(
      const Offset(24, 64),
      4.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = const Color(0xFFFFD65A),
    );
  }

  void _mago(Canvas c) {
    // Barba branca longa.
    _poly(c, const [
      Offset(30, 58),
      Offset(70, 58),
      Offset(62, 92),
      Offset(50, 98),
      Offset(38, 92),
    ], const Color(0xFFF4F1FA));
    _ellipse(c, 50, 52, 44, 40, _skin);
    _dotEye(c, 41, 52, 3.2);
    _dotEye(c, 59, 52, 3.2);
    _ellipse(c, 50, 60, 8, 10, _skinDark);
    // Bigode sobre a barba.
    _ellipse(c, 42, 67, 17, 8, const Color(0xFFF4F1FA));
    _ellipse(c, 58, 67, 17, 8, const Color(0xFFF4F1FA));
    // Chapéu pontudo na cor do jogador, com estrelas.
    _poly(c, const [
      Offset(30, 42),
      Offset(58, 6),
      Offset(66, 14),
      Offset(70, 42),
    ], cor);
    _ellipse(c, 50, 43, 58, 13, _darken(cor, 0.18));
    _star(c, 52, 26, 5, const Color(0xFFFFD65A));
    _star(c, 43, 36, 3.6, Colors.white.withValues(alpha: 0.9));
    _circle(c, 60, 34, 2.2, Colors.white.withValues(alpha: 0.9));
  }

  void _chef(Canvas c) {
    _ellipse(c, 50, 62, 50, 48, _skin);
    _eye(c, 40, 60, 4.4);
    _eye(c, 60, 60, 4.4);
    _cheeks(c, 70, spread: 18);
    // Bigodão.
    _ellipse(c, 41, 72, 20, 9, const Color(0xFF4A3226));
    _ellipse(c, 59, 72, 20, 9, const Color(0xFF4A3226));
    _smile(c, 50, 74, 12);
    // Toque de chef: nuvem branca + faixa.
    _circle(c, 34, 38, 13, Colors.white);
    _circle(c, 50, 30, 16, Colors.white);
    _circle(c, 66, 38, 13, Colors.white);
    _rrect(c, 50, 45, 46, 13, 6, Colors.white);
    _rrect(c, 50, 50, 46, 5, 2.5, const Color(0xFFE3E0F2));
    // Lenço no pescoço na cor do jogador.
    _poly(c, const [Offset(36, 86), Offset(64, 86), Offset(50, 99)], cor);
    _circle(c, 50, 87, 4, _darken(cor, 0.25));
  }

  void _fantasma(Canvas c) {
    // Corpo com barra ondulada.
    final body = Path()
      ..moveTo(26, 88)
      ..lineTo(26, 52)
      ..arcToPoint(
        const Offset(74, 52),
        radius: const Radius.circular(24),
        clockwise: true,
      )
      ..lineTo(74, 88)
      ..quadraticBezierTo(68, 80, 62, 88)
      ..quadraticBezierTo(56, 80, 50, 88)
      ..quadraticBezierTo(44, 80, 38, 88)
      ..quadraticBezierTo(32, 80, 26, 88)
      ..close();
    c.drawPath(body, _fill(const Color(0xFFF7F5FF)));
    // Bracinhos.
    _ellipse(c, 24, 66, 14, 9, const Color(0xFFF7F5FF));
    _ellipse(c, 76, 66, 14, 9, const Color(0xFFF7F5FF));
    _ellipse(c, 41, 54, 8, 12, _ink);
    _ellipse(c, 59, 54, 8, 12, _ink);
    _circle(c, 39.5, 50, 1.8, Colors.white);
    _circle(c, 57.5, 50, 1.8, Colors.white);
    _ellipse(c, 50, 66, 9, 11, _ink);
    _cheeks(c, 64, spread: 16);
    // Laço na cor do jogador.
    _poly(c, const [Offset(64, 30), Offset(52, 23), Offset(53, 37)], cor);
    _poly(c, const [Offset(64, 30), Offset(76, 23), Offset(75, 37)], cor);
    _circle(c, 64, 30, 3.8, _darken(cor, 0.25));
  }

  void _estrela(Canvas c) {
    _star(c, 50, 52, 38, const Color(0xFFFFD65A));
    _eye(c, 41, 50, 5);
    _eye(c, 59, 50, 5);
    _smile(c, 50, 56, 17);
    _cheeks(c, 60, spread: 15);
    // Óculos de sol na testa, armação na cor do jogador.
    _rrect(c, 38, 30, 17, 12, 5, _ink);
    _rrect(c, 62, 30, 17, 12, 5, _ink);
    c.drawLine(
      const Offset(46, 30),
      const Offset(54, 30),
      Paint()
        ..strokeWidth = 3.4
        ..color = cor,
    );
    _rrect(c, 38, 25, 17, 4, 2, cor);
    _rrect(c, 62, 25, 17, 4, 2, cor);
  }

  void _star(Canvas c, double cx, double cy, double r, Color color) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? r : r * 0.52;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final point = Offset(
        cx + radius * math.cos(angle),
        cy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    c.drawPath(path, _fill(color));
  }
}
