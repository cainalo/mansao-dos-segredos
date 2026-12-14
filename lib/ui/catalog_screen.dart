/// Catálogo visual da Turmora.
/// Cada jogo tem uma identidade própria; as partidas continuam sendo
/// multiplayer por celular, com um aparelho anfitrião e os demais convidados.
library;

import 'package:material_ui/material_ui.dart';

import '../multiplayer/cidade_dorme_adapter.dart';
import 'brand.dart';
import 'complete_frase_screen.dart';
import 'join_room_screen.dart';
import 'multiplayer_entry.dart';
import 'update_notice.dart';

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
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(19, 16, 19, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const TurmoraLogo(
                      markSize: 43,
                      showTagline: false,
                      compact: true,
                    ),
                    const Spacer(),
                    Container(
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
                            Icons.wifi_tethering,
                            color: TurmoraColors.mint,
                            size: 14,
                          ),
                          SizedBox(width: 7),
                          Text(
                            'MULTIPLAYER',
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
                  ],
                ),
                const UpdateNotice(),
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
                const SizedBox(height: 23),
                _GamePoster(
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
                  onTap: () => _open(
                    context,
                    const CompleteFraseSetupScreen(),
                  ),
                ),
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
                              crossAxisAlignment: CrossAxisAlignment.start,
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
    );
  }
}

class _GamePoster extends StatelessWidget {
  const _GamePoster({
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
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(28);
    return Material(
      color: colors.first,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.15),
            ),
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
                Positioned(
                  right: 17,
                  bottom: 18,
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
              ],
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
          Rect.fromCenter(
            center: p.translate(0, 4),
            width: 12,
            height: 20,
          ),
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
