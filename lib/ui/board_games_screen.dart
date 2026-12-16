/// Interfaces de tabuleiro: mapas, territórios e investigação sincronizados
/// entre os celulares dos participantes.
library;

// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';

Map<String, Object?> _boardMap(Object? value) {
  if (value is! Map) return <String, Object?>{};
  return value.map((key, item) => MapEntry(key.toString(), item));
}

List<Map<String, Object?>> _boardMaps(Object? value) {
  if (value is! List) return <Map<String, Object?>>[];
  return value.whereType<Map>().map(_boardMap).toList();
}

List<int> _boardInts(Object? value) {
  if (value is! List) return <int>[];
  return value.whereType<num>().map((item) => item.toInt()).toList();
}

String _boardString(Object? value, [String fallback = '']) =>
    value is String ? value : fallback;

int _boardInt(Object? value, [int fallback = 0]) =>
    value is num ? value.toInt() : fallback;

const _boardInk = Color(0xFF111B2B);
const _boardPanel = Color(0xFF1B293D);
const _boardPaper = Color(0xFFF2E9D8);
const _boardGold = Color(0xFFD4AD68);
const _boardMuted = Color(0xFFAEB9C7);

Widget buildBoardGameView({
  required Map<String, Object?> view,
  required void Function(Map<String, Object?> action) onAction,
}) {
  switch (view['gameId']) {
    case 'rastro-sombrio':
      return RastroSombrioView(view: view, onAction: onAction);
    case 'territorios':
      return TerritoriosView(view: view, onAction: onAction);
    case 'mansao-13':
      return Mansao13View(view: view, onAction: onAction);
    case 'quiz-classico':
      return QuizClassicoView(view: view, onAction: onAction);
    case 'forca-cooperativa':
      return ForcaCooperativaView(view: view, onAction: onAction);
    case 'perfil-secreto':
      return PerfilSecretoView(view: view, onAction: onAction);
    case 'imperio-urbano':
      return ImperioUrbanoView(view: view, onAction: onAction);
    case 'grande-expedicao':
      return GrandeExpedicaoView(view: view, onAction: onAction);
    default:
      return const SizedBox.shrink();
  }
}

class _BoardScaffold extends StatelessWidget {
  const _BoardScaffold({
    required this.title,
    required this.eyebrow,
    required this.child,
    this.trailing,
  });

  final String title;
  final String eyebrow;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _boardInk,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 13, 18, 12),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 35,
                    decoration: BoxDecoration(color: _boardGold, borderRadius: BorderRadius.circular(4)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(eyebrow.toUpperCase(), style: const TextStyle(color: _boardGold, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.8)),
                        const SizedBox(height: 3),
                        Text(title, style: const TextStyle(color: _boardPaper, fontSize: 22, height: 1, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  ?trailing,
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 26),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BoardPanel extends StatelessWidget {
  const _BoardPanel({required this.child, this.padding = const EdgeInsets.all(14), this.accent = _boardGold});
  final Widget child;
  final EdgeInsets padding;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: _boardPanel,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: accent.withValues(alpha: 0.34)),
        ),
        child: child,
      );
}

class _BoardAction extends StatelessWidget {
  const _BoardAction({required this.label, required this.onPressed, this.secondary = false, this.enabled = true});
  final String label;
  final VoidCallback? onPressed;
  final bool secondary;
  final bool enabled;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: enabled ? onPressed : null,
          style: FilledButton.styleFrom(
            backgroundColor: secondary ? const Color(0xFF35465C) : _boardGold,
            foregroundColor: secondary ? _boardPaper : _boardInk,
            disabledBackgroundColor: const Color(0xFF2A3748),
            disabledForegroundColor: _boardMuted,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 15),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Text(label.toUpperCase(), textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)),
        ),
      );
}

class _BoardTag extends StatelessWidget {
  const _BoardTag(this.text, {this.color = _boardGold});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: color.withValues(alpha: 0.38)),
        ),
        child: Text(text.toUpperCase(), style: TextStyle(color: color, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 0.8)),
      );
}

class RastroSombrioView extends StatefulWidget {
  const RastroSombrioView({super.key, required this.view, required this.onAction});
  final Map<String, Object?> view;
  final void Function(Map<String, Object?> action) onAction;

  @override
  State<RastroSombrioView> createState() => _RastroSombrioViewState();
}

class _RastroSombrioViewState extends State<RastroSombrioView> {
  int? _selectedDestination;

  Offset _stationPoint(int index, Size size) {
    const xMargin = 31.0;
    const yMargin = 26.0;
    return Offset(
      xMargin + (size.width - xMargin * 2) * (index % 5) / 4,
      yMargin + (size.height - yMargin * 2) * (index ~/ 5) / 3,
    );
  }

  void _tapMap(TapUpDetails details, Size size, List<int> available) {
    var closest = -1;
    var distance = double.infinity;
    for (var index = 0; index < 20; index++) {
      final candidate = (_stationPoint(index, size) - details.localPosition).distance;
      if (candidate < distance) {
        closest = index;
        distance = candidate;
      }
    }
    if (distance < 33 && available.contains(closest)) {
      setState(() => _selectedDestination = closest);
    }
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final stations = (view['stations'] as List?)?.whereType<String>().toList() ?? const <String>[];
    final edges = (view['edges'] as List?)
            ?.whereType<List>()
            .map((edge) => edge.whereType<num>().map((value) => value.toInt()).toList())
            .toList() ?? const <List<int>>[];
    final players = _boardMaps(view['players']);
    final available = _boardInts(view['availableMoves']);
    final role = _boardString(view['myRole']);
    final isMyTurn = view['isMyTurn'] == true;
    final finished = view['phase'] == 'finished';
    final lastKnown = view['lastKnownPosition'] is int ? view['lastKnownPosition'] as int : null;
    final fugitivePosition = view['fugitivePosition'] is int ? view['fugitivePosition'] as int : null;
    final selectedName = _selectedDestination == null || _selectedDestination! >= stations.length
        ? null : stations[_selectedDestination!];

    return _BoardScaffold(
      title: 'Rastro Sombrio',
      eyebrow: 'Perseguição urbana · 2–6 jogadores',
      trailing: _BoardTag(role == 'fugitivo' ? 'Fugitivo' : 'Investigador',
          color: role == 'fugitivo' ? const Color(0xFFE57B65) : const Color(0xFF8FB9E4)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BoardPanel(
            accent: role == 'fugitivo' ? const Color(0xFFE57B65) : const Color(0xFF8FB9E4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('RODADA ' + _boardInt(view['round']).toString() + ' / 12',
                          style: const TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                      const SizedBox(height: 5),
                      Text(
                        finished ? _boardString(view['winnerName']) + ' venceu' :
                        (isMyTurn ? 'Sua vez de mover' : 'Vez de ' + _boardString(view['currentPlayerName'])),
                        style: const TextStyle(color: _boardPaper, fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
                Icon(role == 'fugitivo' ? Icons.directions_run_rounded : Icons.travel_explore_rounded,
                    color: role == 'fugitivo' ? const Color(0xFFE57B65) : const Color(0xFF8FB9E4), size: 33),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _BoardPanel(
            padding: const EdgeInsets.fromLTRB(9, 12, 9, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(7, 0, 7, 8),
                  child: Text('MAPA DE ESTAÇÕES', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.3)),
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final size = Size(constraints.maxWidth, 260);
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) => _tapMap(details, size, available),
                      child: CustomPaint(
                        size: size,
                        painter: _RastroBoardPainter(
                          stations: stations,
                          edges: edges,
                          players: players,
                          selected: _selectedDestination,
                          available: available.toSet(),
                          lastKnown: lastKnown,
                          fugitivePosition: fugitivePosition,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 5),
                const Text('Toque numa estação conectada para selecionar o próximo movimento.',
                    style: TextStyle(color: _boardMuted, fontSize: 10)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _BoardPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('REGISTRO DA PERSEGUIÇÃO',
                    style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                const SizedBox(height: 7),
                Text(_boardString(view['result']), style: const TextStyle(color: _boardPaper, fontSize: 12, height: 1.45)),
                if (role != 'fugitivo' && lastKnown != null && lastKnown < stations.length) ...[
                  const SizedBox(height: 8),
                  _BoardTag('Último avistamento: ' + stations[lastKnown], color: const Color(0xFFE6A46D)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (finished)
            _BoardPanel(
              accent: const Color(0xFF8EBE91),
              child: Column(
                children: [
                  const Icon(Icons.emoji_events_rounded, color: _boardGold, size: 38),
                  const SizedBox(height: 8),
                  Text(_boardString(view['winnerName']) + ' venceram!',
                      style: const TextStyle(color: _boardPaper, fontWeight: FontWeight.w900, fontSize: 18)),
                  const SizedBox(height: 4),
                  const Text('A partida foi encerrada.', style: TextStyle(color: _boardMuted, fontSize: 11)),
                ],
              ),
            )
          else if (isMyTurn)
            _BoardPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(selectedName == null ? 'Escolha seu destino' : 'Destino: ' + selectedName,
                      style: const TextStyle(color: _boardPaper, fontSize: 15, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 9),
                  _BoardAction(
                    label: 'Confirmar movimento',
                    enabled: _selectedDestination != null && available.contains(_selectedDestination),
                    onPressed: () {
                      final destination = _selectedDestination;
                      if (destination == null) return;
                      widget.onAction({'kind': 'move', 'to': destination});
                      setState(() => _selectedDestination = null);
                    },
                  ),
                ],
              ),
            )
          else
            _BoardPanel(
              child: Text('Aguarde: ' + _boardString(view['currentPlayerName']) + ' está escolhendo uma rota.',
                  style: const TextStyle(color: _boardMuted, fontSize: 12)),
            ),
          const SizedBox(height: 12),
          _BoardPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('PEÇAS EM CAMPO', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                const SizedBox(height: 9),
                for (final player in players)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Row(
                      children: [
                        Container(
                          width: 8, height: 8,
                          decoration: BoxDecoration(
                            color: player['role'] == 'fugitivo' ? const Color(0xFFE57B65) : const Color(0xFF8FB9E4),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_boardString(player['name']), style: const TextStyle(color: _boardPaper, fontSize: 11))),
                        Text(
                          player['position'] is int
                              ? stations[_boardInt(player['position'])]
                              : (player['isMe'] == true && role == 'fugitivo' ? 'Posição secreta' : 'Não localizado'),
                          style: const TextStyle(color: _boardMuted, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RastroBoardPainter extends CustomPainter {
  _RastroBoardPainter({
    required this.stations, required this.edges, required this.players,
    required this.selected, required this.available, required this.lastKnown,
    required this.fugitivePosition,
  });

  final List<String> stations;
  final List<List<int>> edges;
  final List<Map<String, Object?>> players;
  final int? selected;
  final Set<int> available;
  final int? lastKnown;
  final int? fugitivePosition;

  Offset _point(int index, Size size) {
    const xMargin = 31.0;
    const yMargin = 26.0;
    return Offset(
      xMargin + (size.width - xMargin * 2) * (index % 5) / 4,
      yMargin + (size.height - yMargin * 2) * (index ~/ 5) / 3,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final road = Paint()
      ..color = const Color(0xFF63758B).withValues(alpha: 0.55)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    for (final edge in edges) {
      if (edge.length < 2) continue;
      canvas.drawLine(_point(edge[0], size), _point(edge[1], size), road);
    }
    for (var index = 0; index < stations.length; index++) {
      final center = _point(index, size);
      final isAvailable = available.contains(index);
      final isSelected = selected == index;
      canvas.drawCircle(center, isSelected ? 14 : 11,
          Paint()..color = isSelected ? _boardGold : (isAvailable ? const Color(0xFF5B9CA0) : const Color(0xFF35475C)));
      canvas.drawCircle(center, isSelected ? 14 : 11, Paint()
        ..color = const Color(0xFFB7C1CC)..style = PaintingStyle.stroke..strokeWidth = 1);
      final number = TextPainter(
        text: TextSpan(text: (index + 1).toString(),
            style: TextStyle(color: isSelected ? _boardInk : Colors.white, fontSize: 8, fontWeight: FontWeight.w900)),
        textDirection: TextDirection.ltr,
      )..layout();
      number.paint(canvas, center - Offset(number.width / 2, number.height / 2));
      final label = TextPainter(
        text: TextSpan(text: stations[index],
            style: const TextStyle(color: Color(0xFFD7E0E8), fontSize: 7, fontWeight: FontWeight.w600)),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 58);
      label.paint(canvas, Offset(center.dx - label.width / 2, center.dy + 13));
    }
    if (lastKnown != null && lastKnown! >= 0 && lastKnown! < stations.length) {
      canvas.drawCircle(_point(lastKnown!, size), 18, Paint()
        ..color = const Color(0xFFE6A46D)..style = PaintingStyle.stroke..strokeWidth = 2);
    }
    for (final player in players) {
      final position = player['position'];
      if (position is! int || position < 0 || position >= stations.length) continue;
      final center = _point(position, size) + const Offset(0, -17);
      final color = player['role'] == 'fugitivo' ? const Color(0xFFE57B65) : const Color(0xFF8FB9E4);
      canvas.drawCircle(center, 7, Paint()..color = color);
      canvas.drawCircle(center, 7, Paint()
        ..color = player['isMe'] == true ? Colors.white : _boardInk
        ..style = PaintingStyle.stroke..strokeWidth = player['isMe'] == true ? 2 : 1);
    }
    if (fugitivePosition != null && fugitivePosition! >= 0 && fugitivePosition! < stations.length) {
      final center = _point(fugitivePosition!, size) + const Offset(0, -18);
      canvas.drawCircle(center, 8, Paint()..color = const Color(0xFFE57B65));
      canvas.drawCircle(center, 8, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(covariant _RastroBoardPainter oldDelegate) =>
      oldDelegate.selected != selected || oldDelegate.lastKnown != lastKnown ||
      oldDelegate.fugitivePosition != fugitivePosition || oldDelegate.available != available ||
      oldDelegate.players != players;
}

class TerritoriosView extends StatefulWidget {
  const TerritoriosView({super.key, required this.view, required this.onAction});
  final Map<String, Object?> view;
  final void Function(Map<String, Object?> action) onAction;

  @override
  State<TerritoriosView> createState() => _TerritoriosViewState();
}

class _TerritoriosViewState extends State<TerritoriosView> {
  int? _selectedFrom;
  int? _selectedTo;
  int _deployCount = 1;

  void _select(Map<String, Object?> territory, String phase, int? myIndex) {
    final id = _boardInt(territory['id']);
    final owner = territory['ownerIndex'];
    setState(() {
      if (phase == 'deploy') {
        _selectedTo = id;
      } else if (phase == 'attack') {
        if (owner == myIndex) {
          _selectedFrom = id;
          _selectedTo = null;
        } else if (_selectedFrom != null) {
          _selectedTo = id;
        }
      } else if (phase == 'fortify' && owner == myIndex) {
        if (_selectedFrom == null || _selectedTo != null) {
          _selectedFrom = id;
          _selectedTo = null;
        } else {
          _selectedTo = id;
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final territories = _boardMaps(view['territories']);
    final players = _boardMaps(view['players']);
    final isMyTurn = view['isMyTurn'] == true;
    final phase = _boardString(view['phase']);
    final myIndex = view['myPlayerIndex'] is int ? view['myPlayerIndex'] as int : null;
    final reinforcements = _boardInt(view['reinforcements']);
    final finished = phase == 'finished';
    if (reinforcements > 0 && _deployCount > reinforcements) _deployCount = reinforcements;
    final phaseLabel = phase == 'deploy' ? 'Mobilize suas tropas' :
        phase == 'attack' ? 'Ataque uma fronteira vizinha' :
        phase == 'fortify' ? 'Reposicione ou encerre' : 'Campanha encerrada';

    return _BoardScaffold(
      title: 'Territórios',
      eyebrow: 'Estratégia de conquista · 2–5 jogadores',
      trailing: _BoardTag('Rodada ' + _boardInt(view['round']).toString()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BoardPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(finished ? 'Campanha encerrada' : phaseLabel,
                    style: const TextStyle(color: _boardPaper, fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(finished ? 'Vencedor: ' + _playersName(players, _boardString(view['winnerId'])) :
                    (isMyTurn ? 'É sua vez.' : 'Vez de ' + _boardString(view['currentPlayerName'])),
                    style: const TextStyle(color: _boardMuted, fontSize: 11)),
                if (isMyTurn && phase == 'deploy') ...[
                  const SizedBox(height: 10),
                  _BoardTag('Tropas disponíveis: ' + reinforcements.toString()),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text('MAPA DE CAMPANHA', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: territories.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 1.04,
            ),
            itemBuilder: (context, index) {
              final territory = territories[index];
              final color = Color(_boardInt(territory['ownerColor'], 0xFF5D5A57));
              final isSelected = _selectedFrom == index || _selectedTo == index;
              return Material(
                color: Color.lerp(_boardPanel, color, 0.3),
                borderRadius: BorderRadius.circular(13),
                child: InkWell(
                  borderRadius: BorderRadius.circular(13),
                  onTap: isMyTurn && !finished ? () => _select(territory, phase, myIndex) : null,
                  child: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: isSelected ? _boardGold : color.withValues(alpha: 0.85), width: isSelected ? 2.6 : 1.1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_boardString(territory['region']).toUpperCase(),
                            style: const TextStyle(color: _boardMuted, fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: 0.8)),
                        const Spacer(),
                        Text(_boardString(territory['name']), maxLines: 2,
                            style: const TextStyle(color: _boardPaper, fontSize: 11, height: 1.05, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 7),
                        Row(children: [
                          Icon(Icons.shield_rounded, color: color, size: 15),
                          const SizedBox(width: 4),
                          Text(_boardInt(territory['troops']).toString(),
                              style: const TextStyle(color: _boardPaper, fontSize: 13, fontWeight: FontWeight.w900)),
                        ]),
                        Text(_boardString(territory['ownerName']), maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: _boardMuted, fontSize: 8)),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          _BoardPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('COMANDANTES', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                const SizedBox(height: 9),
                for (final player in players)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Row(
                      children: [
                        Container(width: 9, height: 9, decoration: BoxDecoration(color: Color(_boardInt(player['color'])), shape: BoxShape.circle)),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_boardString(player['name']), style: const TextStyle(color: _boardPaper, fontSize: 11))),
                        Text(_boardInt(player['territories']).toString() + ' territórios · ' +
                            _boardInt(player['troops']).toString() + ' tropas',
                            style: const TextStyle(color: _boardMuted, fontSize: 9)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _BoardPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('RELATÓRIO DE CAMPO', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                const SizedBox(height: 6),
                Text(_boardString(view['lastAction']), style: const TextStyle(color: _boardPaper, fontSize: 11, height: 1.4)),
              ],
            ),
          ),
          if (!finished && isMyTurn) ...[
            const SizedBox(height: 12),
            _BoardPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(phaseLabel.toUpperCase(), style: const TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
                  const SizedBox(height: 8),
                  if (phase == 'deploy') ...[
                    Text(_selectedTo == null ? 'Selecione um território seu.' :
                        'Destino: ' + _boardString(territories[_selectedTo!]['name']),
                        style: const TextStyle(color: _boardPaper, fontSize: 12)),
                    if (reinforcements > 1) ...[
                      const SizedBox(height: 8),
                      Row(children: [
                        const Text('Tropas', style: TextStyle(color: _boardMuted, fontSize: 10)),
                        const Spacer(),
                        Text(_deployCount.toString(), style: const TextStyle(color: _boardGold, fontWeight: FontWeight.w900)),
                      ]),
                      Slider(
                        value: _deployCount.clamp(1, reinforcements).toDouble(),
                        min: 1, max: reinforcements.toDouble(), divisions: reinforcements - 1,
                        activeColor: _boardGold,
                        onChanged: (value) => setState(() => _deployCount = value.round()),
                      ),
                    ],
                    _BoardAction(
                      label: 'Mobilizar tropas',
                      enabled: _selectedTo != null && _selectedTo! < territories.length &&
                          territories[_selectedTo!]['ownerIndex'] == myIndex && reinforcements > 0,
                      onPressed: () => widget.onAction({
                        'kind': 'deploy', 'territory': _selectedTo,
                        'count': _deployCount.clamp(1, reinforcements),
                      }),
                    ),
                  ] else if (phase == 'attack') ...[
                    Text(
                      _selectedFrom == null ? 'Selecione seu território de origem.' :
                      _selectedTo == null ? 'Agora selecione uma fronteira inimiga vizinha.' :
                      _boardString(territories[_selectedFrom!]['name']) + ' → ' +
                          _boardString(territories[_selectedTo!]['name']),
                      style: const TextStyle(color: _boardPaper, fontSize: 12),
                    ),
                    const SizedBox(height: 9),
                    _BoardAction(
                      label: 'Lançar ataque',
                      enabled: _selectedFrom != null && _selectedTo != null,
                      onPressed: () {
                        widget.onAction({'kind': 'attack', 'from': _selectedFrom, 'to': _selectedTo});
                        setState(() { _selectedFrom = null; _selectedTo = null; });
                      },
                    ),
                    const SizedBox(height: 7),
                    _BoardAction(label: 'Encerrar ofensiva', secondary: true,
                        onPressed: () {
                          widget.onAction({'kind': 'finish_attacks'});
                          setState(() { _selectedFrom = null; _selectedTo = null; });
                        }),
                  ] else if (phase == 'fortify') ...[
                    const Text('Você pode mover tropas entre dois territórios seus conectados.',
                        style: TextStyle(color: _boardMuted, fontSize: 10, height: 1.4)),
                    const SizedBox(height: 8),
                    Text(
                      _selectedFrom == null ? 'Selecione a origem.' :
                      _selectedTo == null ? 'Selecione o destino.' :
                      _boardString(territories[_selectedFrom!]['name']) + ' → ' +
                          _boardString(territories[_selectedTo!]['name']),
                      style: const TextStyle(color: _boardPaper, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    _BoardAction(
                      label: 'Mover 1 tropa',
                      enabled: _selectedFrom != null && _selectedTo != null,
                      onPressed: () {
                        widget.onAction({'kind': 'fortify', 'from': _selectedFrom, 'to': _selectedTo, 'count': 1});
                        setState(() { _selectedFrom = null; _selectedTo = null; });
                      },
                    ),
                    const SizedBox(height: 7),
                    _BoardAction(label: 'Finalizar meu turno', secondary: true,
                        onPressed: () => widget.onAction({'kind': 'end_turn'})),
                  ],
                ],
              ),
            ),
          ] else if (finished) ...[
            const SizedBox(height: 12),
            _BoardPanel(
              accent: const Color(0xFF8EBE91),
              child: Center(
                child: Column(
                  children: [
                    const Icon(Icons.military_tech_rounded, color: _boardGold, size: 42),
                    const SizedBox(height: 7),
                    Text(_playersName(players, _boardString(view['winnerId'])) + ' venceu!',
                        style: const TextStyle(color: _boardPaper, fontSize: 18, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            _BoardPanel(child: Text('Aguarde as ordens de ' + _boardString(view['currentPlayerName']) + '.',
                style: const TextStyle(color: _boardMuted, fontSize: 11))),
          ],
        ],
      ),
    );
  }

  String _playersName(List<Map<String, Object?>> players, String id) {
    for (final player in players) {
      if (player['id'] == id) return _boardString(player['name']);
    }
    return 'O comandante';
  }
}

class Mansao13View extends StatefulWidget {
  const Mansao13View({super.key, required this.view, required this.onAction});
  final Map<String, Object?> view;
  final void Function(Map<String, Object?> action) onAction;

  @override
  State<Mansao13View> createState() => _Mansao13ViewState();
}

class _Mansao13ViewState extends State<Mansao13View> {
  int? _selectedRoom;
  int _suspect = 0;
  int _object = 0;
  int _accuseSuspect = 0;
  int _accuseRoom = 0;
  int _accuseObject = 0;
  bool _showAccusation = false;

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final rooms = (view['rooms'] as List?)?.whereType<String>().toList() ?? const <String>[];
    final suspects = (view['suspects'] as List?)?.whereType<String>().toList() ?? const <String>[];
    final objects = (view['objects'] as List?)?.whereType<String>().toList() ?? const <String>[];
    final players = _boardMaps(view['players']);
    final hand = _boardMaps(view['hand']);
    final notebook = _boardMaps(view['notebook']);
    final availableRooms = _boardInts(view['availableRooms']);
    final phase = _boardString(view['phase']);
    final current = view['isMyTurn'] == true;
    final canSuggest = view['canSuggest'] == true;
    final canRespond = view['canRespond'] == true;
    final finished = phase == 'finished';
    final myPosition = _boardInt(view['myPosition']);

    return _BoardScaffold(
      title: 'Mansão 13',
      eyebrow: 'Mistério e dedução · 3–6 jogadores',
      trailing: const _BoardTag('Caso confidencial'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BoardPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  finished ? 'O caso foi encerrado' :
                  (current ? (phase == 'suggest' ? 'Faça sua sugestão' : 'Sua vez de investigar') :
                    phase == 'response' ? _boardString(view['responsePlayerName']) + ' está analisando uma carta' :
                    'Vez de ' + _boardString(view['currentPlayerName'])),
                  style: const TextStyle(color: _boardPaper, fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 5),
                const Text('Descubra quem agiu, em qual sala e com qual objeto. Suas cartas e deduções são privadas.',
                    style: TextStyle(color: _boardMuted, fontSize: 10, height: 1.4)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text('PLANTA DA MANSÃO', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: rooms.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 1.24,
            ),
            itemBuilder: (context, index) {
              final isCurrentRoom = myPosition == index;
              final canMove = availableRooms.contains(index);
              final occupants = players.where((player) => player['position'] == index).toList();
              return Material(
                color: isCurrentRoom ? const Color(0xFF4C463A) : const Color(0xFF28364A),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: current && phase == 'move' && canMove
                      ? () => setState(() => _selectedRoom = index) : null,
                  child: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _selectedRoom == index ? _boardGold :
                            (isCurrentRoom ? const Color(0xFF8FB9E4) : const Color(0xFF607084)),
                        width: _selectedRoom == index || isCurrentRoom ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(_roomIcon(index), color: _boardGold, size: 19),
                        const Spacer(),
                        Text(rooms[index], maxLines: 2,
                            style: const TextStyle(color: _boardPaper, fontSize: 10, fontWeight: FontWeight.w800, height: 1.05)),
                        const SizedBox(height: 4),
                        Text(occupants.map((p) => _boardString(p['name']).split(' ').first).join(', '),
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: _boardMuted, fontSize: 8)),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          if (!finished && current && phase == 'move') ...[
            _BoardPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('MOVIMENTO', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                  const SizedBox(height: 6),
                  Text(_selectedRoom == null ? 'Escolha uma sala conectada à sua posição.' :
                      'Destino: ' + rooms[_selectedRoom!],
                      style: const TextStyle(color: _boardPaper, fontSize: 12)),
                  const SizedBox(height: 9),
                  _BoardAction(
                    label: 'Entrar na sala',
                    enabled: _selectedRoom != null && availableRooms.contains(_selectedRoom),
                    onPressed: () {
                      widget.onAction({'kind': 'move', 'room': _selectedRoom});
                      setState(() => _selectedRoom = null);
                    },
                  ),
                ],
              ),
            ),
          ] else if (!finished && canSuggest) ...[
            _BoardPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('SUA SUGESTÃO', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                  const SizedBox(height: 5),
                  Text('Quem esteve em ' + rooms[myPosition] + ' e qual objeto estava envolvido?',
                      style: const TextStyle(color: _boardPaper, fontSize: 12)),
                  const SizedBox(height: 11),
                  _BoardChoice(label: 'Suspeito', value: _suspect, options: suspects,
                      onChanged: (value) => setState(() => _suspect = value)),
                  const SizedBox(height: 7),
                  _BoardChoice(label: 'Objeto', value: _object, options: objects,
                      onChanged: (value) => setState(() => _object = value)),
                  const SizedBox(height: 10),
                  _BoardAction(label: 'Apresentar sugestão',
                      onPressed: () => widget.onAction({'kind': 'suggest', 'suspect': _suspect, 'object': _object})),
                ],
              ),
            ),
          ] else if (!finished && canRespond) ...[
            _BoardPanel(
              accent: const Color(0xFF8FB9E4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('RESPOSTA CONFIDENCIAL', style: TextStyle(color: Color(0xFF8FB9E4), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                  const SizedBox(height: 6),
                  const Text('Você possui uma carta que contradiz a sugestão. Escolha uma para mostrar somente ao investigador.',
                      style: TextStyle(color: _boardPaper, fontSize: 11, height: 1.4)),
                  const SizedBox(height: 9),
                  for (final card in _boardMaps(view['matchingCards']))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: _BoardAction(
                        label: 'Mostrar: ' + _boardString(card['label']),
                        onPressed: () => widget.onAction({'kind': 'show_card', 'cardId': card['id']}),
                        secondary: true,
                      ),
                    ),
                ],
              ),
            ),
          ] else if (!finished) ...[
            _BoardPanel(child: Text('Aguarde. A investigação está sendo conduzida por ' +
                _boardString(view['currentPlayerName']) + '.',
                style: const TextStyle(color: _boardMuted, fontSize: 11))),
          ],
          if (!finished && current && (phase == 'move' || phase == 'suggest')) ...[
            const SizedBox(height: 9),
            _BoardPanel(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () => setState(() => _showAccusation = !_showAccusation),
                    child: Row(
                      children: [
                        const Expanded(child: Text('FAZER UMA ACUSAÇÃO',
                            style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1))),
                        Icon(_showAccusation ? Icons.expand_less : Icons.expand_more, color: _boardGold),
                      ],
                    ),
                  ),
                  if (_showAccusation) ...[
                    const SizedBox(height: 10),
                    _BoardChoice(label: 'Responsável', value: _accuseSuspect, options: suspects,
                        onChanged: (value) => setState(() => _accuseSuspect = value)),
                    const SizedBox(height: 7),
                    _BoardChoice(label: 'Sala', value: _accuseRoom, options: rooms,
                        onChanged: (value) => setState(() => _accuseRoom = value)),
                    const SizedBox(height: 7),
                    _BoardChoice(label: 'Objeto', value: _accuseObject, options: objects,
                        onChanged: (value) => setState(() => _accuseObject = value)),
                    const SizedBox(height: 9),
                    _BoardAction(label: 'Confirmar acusação',
                        onPressed: () => widget.onAction({
                          'kind': 'accuse', 'suspect': _accuseSuspect,
                          'room': _accuseRoom, 'object': _accuseObject,
                        })),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          _BoardPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('SUAS CARTAS', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6, runSpacing: 6,
                  children: [
                    for (final card in hand)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                        decoration: BoxDecoration(color: const Color(0xFF36475D),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF71849A))),
                        child: Text(_boardString(card['label']),
                            style: const TextStyle(color: _boardPaper, fontSize: 9, fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 9),
          _BoardPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('SEU CADERNO DE DEDUÇÕES', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                const SizedBox(height: 7),
                if (notebook.isEmpty)
                  const Text('Nenhuma carta foi revelada a você ainda.', style: TextStyle(color: _boardMuted, fontSize: 10))
                else
                  Wrap(
                    spacing: 6, runSpacing: 6,
                    children: [
                      for (final card in notebook)
                        _BoardTag(_boardString(card['label']), color: const Color(0xFF8FB9E4)),
                    ],
                  ),
              ],
            ),
          ),
          if (view['suggestion'] is Map) ...[
            const SizedBox(height: 9),
            _BoardPanel(
              accent: const Color(0xFF8FB9E4),
              child: Text(
                _boardMap(view['suggestion'])['result'] == 'carta_revelada'
                    ? 'Uma carta foi mostrada em particular ao investigador da rodada.'
                    : 'Ninguém conseguiu contradizer a última sugestão.',
                style: const TextStyle(color: _boardPaper, fontSize: 10, height: 1.4),
              ),
            ),
          ],
          if (finished) ...[
            const SizedBox(height: 12),
            _BoardPanel(
              accent: const Color(0xFF8EBE91),
              child: Column(
                children: [
                  const Icon(Icons.policy_rounded, color: _boardGold, size: 42),
                  const SizedBox(height: 6),
                  Text(_winnerName(players, _boardString(view['winnerId'])),
                      style: const TextStyle(color: _boardPaper, fontSize: 19, fontWeight: FontWeight.w900)),
                  const Text('resolveu o caso.', style: TextStyle(color: _boardMuted, fontSize: 11)),
                  const SizedBox(height: 11),
                  if (view['solution'] is Map)
                    Text(
                      'SOLUÇÃO: ' + _boardString(_boardMap(view['solution'])['suspect']) + ' · ' +
                          _boardString(_boardMap(view['solution'])['room']) + ' · ' +
                          _boardString(_boardMap(view['solution'])['object']),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: _boardGold, fontSize: 10, fontWeight: FontWeight.w900),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          _BoardPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('INVESTIGADORES', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                const SizedBox(height: 8),
                for (final player in players)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Expanded(child: Text(_boardString(player['name']), style: const TextStyle(color: _boardPaper, fontSize: 10))),
                        Text(
                          player['eliminated'] == true ? 'FORA DA INVESTIGAÇÃO' : rooms[_boardInt(player['position'])],
                          style: TextStyle(color: player['eliminated'] == true ? const Color(0xFFE57B65) : _boardMuted,
                              fontSize: 8, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _winnerName(List<Map<String, Object?>> players, String id) {
    for (final player in players) {
      if (player['id'] == id) return _boardString(player['name']);
    }
    return 'Investigador';
  }

  IconData _roomIcon(int index) {
    const icons = [
      Icons.menu_book_rounded, Icons.palette_outlined, Icons.local_florist_outlined,
      Icons.nights_stay_outlined, Icons.wine_bar_outlined,
    ];
    return icons[index % icons.length];
  }
}




class _ExpeditionMapPainter extends CustomPainter {
  const _ExpeditionMapPainter({
    required this.stage,
    required this.completed,
    required this.won,
  });

  final int stage;
  final int completed;
  final bool won;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(bounds, const Radius.circular(12)),
      Paint()..color = const Color(0xFF203A37),
    );

    final farHill = Path()
      ..moveTo(0, size.height * .58)
      ..quadraticBezierTo(size.width * .22, size.height * .16, size.width * .42, size.height * .53)
      ..quadraticBezierTo(size.width * .68, size.height * .08, size.width, size.height * .43)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(farHill, Paint()..color = const Color(0xFF2C5147));

    final nearHill = Path()
      ..moveTo(0, size.height * .78)
      ..quadraticBezierTo(size.width * .28, size.height * .45, size.width * .52, size.height * .75)
      ..quadraticBezierTo(size.width * .78, size.height * .42, size.width, size.height * .7)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(nearHill, Paint()..color = const Color(0xFF345D4C));

    final points = <Offset>[
      Offset(size.width * .08, size.height * .73),
      Offset(size.width * .19, size.height * .43),
      Offset(size.width * .31, size.height * .61),
      Offset(size.width * .43, size.height * .3),
      Offset(size.width * .55, size.height * .56),
      Offset(size.width * .67, size.height * .28),
      Offset(size.width * .8, size.height * .48),
      Offset(size.width * .93, size.height * .2),
    ];

    final trail = Path()..moveTo(points.first.dx, points.first.dy);
    for (var index = 1; index < points.length; index++) {
      final previous = points[index - 1];
      final current = points[index];
      final middle = Offset((previous.dx + current.dx) / 2, (previous.dy + current.dy) / 2);
      trail.quadraticBezierTo(previous.dx, previous.dy, middle.dx, middle.dy);
    }
    trail.lineTo(points.last.dx, points.last.dy);
    canvas.drawPath(trail, Paint()
      ..color = const Color(0xFFB9B79C).withValues(alpha: .7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round);

    for (var index = 0; index < points.length - 1; index++) {
      if (index >= completed) continue;
      final segment = Path()
        ..moveTo(points[index].dx, points[index].dy)
        ..lineTo(points[index + 1].dx, points[index + 1].dy);
      canvas.drawPath(segment, Paint()
        ..color = const Color(0xFFD6B875)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round);
    }

    final currentIndex = stage.clamp(1, points.length).toInt() - 1;
    for (var index = 0; index < points.length; index++) {
      final point = points[index];
      final reached = won || index < completed;
      final isCurrent = !won && index == currentIndex;
      final color = reached
          ? const Color(0xFF8EBE91)
          : (isCurrent ? const Color(0xFFFFD27A) : const Color(0xFF8D9B8A));
      canvas.drawCircle(point, isCurrent ? 8 : 6, Paint()..color = color);
      canvas.drawCircle(point, isCurrent ? 11 : 9, Paint()
        ..color = color.withValues(alpha: .2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5);
    }

    final mountain = Path()
      ..moveTo(size.width * .82, size.height * .34)
      ..lineTo(size.width * .9, size.height * .08)
      ..lineTo(size.width * .98, size.height * .34)
      ..close();
    canvas.drawPath(mountain, Paint()..color = const Color(0xFF9AA99B));
    final peak = Path()
      ..moveTo(size.width * .885, size.height * .13)
      ..lineTo(size.width * .9, size.height * .08)
      ..lineTo(size.width * .918, size.height * .15)
      ..close();
    canvas.drawPath(peak, Paint()..color = const Color(0xFFE8E1CB));

    final compassCenter = Offset(size.width * .09, size.height * .18);
    canvas.drawCircle(compassCenter, 13, Paint()
      ..color = const Color(0xFFD6B875).withValues(alpha: .22));
    final needle = Path()
      ..moveTo(compassCenter.dx, compassCenter.dy - 8)
      ..lineTo(compassCenter.dx + 4, compassCenter.dy + 5)
      ..lineTo(compassCenter.dx, compassCenter.dy + 2)
      ..lineTo(compassCenter.dx - 4, compassCenter.dy + 5)
      ..close();
    canvas.drawPath(needle, Paint()..color = const Color(0xFFD6B875));
  }

  @override
  bool shouldRepaint(covariant _ExpeditionMapPainter oldDelegate) =>
      oldDelegate.stage != stage ||
      oldDelegate.completed != completed ||
      oldDelegate.won != won;
}

class GrandeExpedicaoView extends StatelessWidget {
  const GrandeExpedicaoView({super.key, required this.view, required this.onAction});
  final Map<String, Object?> view;
  final void Function(Map<String, Object?> action) onAction;

  @override
  Widget build(BuildContext context) {
    final players = _boardMaps(view['players']);
    final stage = _boardInt(view['stage'], 1);
    final totalStages = _boardInt(view['totalStages'], 8);
    final health = _boardInt(view['health']);
    final maxHealth = _boardInt(view['maxHealth'], 8);
    final supplies = _boardInt(view['supplies']);
    final compasses = _boardInt(view['compasses']);
    final difficulty = _boardInt(view['difficulty']);
    final bonus = _boardInt(view['preparedBonus']);
    final isMyTurn = view['isMyTurn'] == true;
    final canExplore = view['canExplore'] == true;
    final canRest = view['canRest'] == true;
    final canPrepare = view['canPrepare'] == true;
    final won = view['phase'] == 'won';
    final finished = view['phase'] == 'won' || view['phase'] == 'lost';

    return _BoardScaffold(
      title: 'A Grande Expedição',
      eyebrow: 'Aventura cooperativa · 2–6 jogadores',
      trailing: _BoardTag('Etapa ' + stage.toString() + ' / ' + totalStages.toString()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BoardPanel(
            accent: const Color(0xFF8EBE91),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  won ? 'A equipe conseguiu!' : (finished ? 'A expedição terminou' :
                    (isMyTurn ? 'Sua decisão' : 'Vez de ' + _boardString(view['currentPlayerName']))),
                  style: const TextStyle(color: _boardPaper, fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                const Text('Uma única equipe. Todos compartilham os mesmos recursos e vencem juntos.',
                  style: TextStyle(color: _boardMuted, fontSize: 10, height: 1.4)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (var index = 0; index < totalStages; index++)
                      Expanded(
                        child: Container(
                          height: 6,
                          margin: EdgeInsets.only(right: index == totalStages - 1 ? 0 : 4),
                          decoration: BoxDecoration(
                            color: index < stage ? const Color(0xFF8EBE91) : const Color(0xFF3B4B5D),
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _BoardPanel(
            padding: const EdgeInsets.all(8),
            accent: const Color(0xFF8EBE91),
            child: SizedBox(
              height: 118,
              width: double.infinity,
              child: CustomPaint(
                painter: _ExpeditionMapPainter(
                  stage: stage,
                  completed: won ? stage : stage - 1,
                  won: won,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _BoardPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('RECURSOS DA EQUIPE', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                const SizedBox(height: 9),
                Row(
                  children: [
                    const Icon(Icons.favorite_rounded, color: Color(0xFFE58E80), size: 19),
                    const SizedBox(width: 6),
                    Text(health.toString() + ' / ' + maxHealth.toString(),
                      style: const TextStyle(color: _boardPaper, fontSize: 11, fontWeight: FontWeight.w900)),
                    const SizedBox(width: 14),
                    const Icon(Icons.inventory_2_rounded, color: Color(0xFFD4AD68), size: 18),
                    const SizedBox(width: 5),
                    Text(supplies.toString() + ' provisões',
                      style: const TextStyle(color: _boardPaper, fontSize: 10, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    const Icon(Icons.auto_awesome_rounded, color: Color(0xFF8FB9E4), size: 17),
                    const SizedBox(width: 4),
                    Text(_boardInt(view['relics']).toString(),
                      style: const TextStyle(color: _boardPaper, fontSize: 10, fontWeight: FontWeight.w900)),
                  ],
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: LinearProgressIndicator(
                    value: maxHealth == 0 ? 0 : health / maxHealth,
                    minHeight: 7,
                    color: const Color(0xFF8EBE91),
                    backgroundColor: const Color(0xFF3B4B5D),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.explore_rounded, color: Color(0xFF8FB9E4), size: 16),
                    const SizedBox(width: 5),
                    Text(compasses.toString() + ' bússolas',
                      style: const TextStyle(color: _boardMuted, fontSize: 9, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    if (bonus > 0) const _BoardTag('BÔNUS +2 ATIVO', color: Color(0xFF8EBE91)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _BoardPanel(
            padding: const EdgeInsets.all(15),
            accent: const Color(0xFF8FB9E4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.terrain_rounded, color: Color(0xFF8FB9E4), size: 23),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_boardString(view['region']).toUpperCase(),
                      style: const TextStyle(color: Color(0xFF8FB9E4), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.4))),
                  ],
                ),
                const SizedBox(height: 7),
                Text(_boardString(view['stageName']),
                  style: const TextStyle(color: _boardPaper, fontSize: 20, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Text(_boardString(view['story']),
                  style: const TextStyle(color: _boardMuted, fontSize: 11, height: 1.5)),
                const SizedBox(height: 11),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2A3B50),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('DESAFIO', style: TextStyle(color: _boardGold, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1)),
                      const SizedBox(height: 4),
                      Text(_boardString(view['challenge']),
                        style: const TextStyle(color: _boardPaper, fontSize: 12, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _BoardPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('RELATÓRIO DA EXPEDIÇÃO', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                const SizedBox(height: 6),
                Text(_boardString(view['result']), style: const TextStyle(color: _boardPaper, fontSize: 11, height: 1.45)),
                if (_boardInt(view['lastDie']) > 0) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _BoardTag('DADO ' + _boardInt(view['lastDie']).toString()),
                      const SizedBox(width: 6),
                      _BoardTag('BÔNUS +' + _boardInt(view['lastBonus']).toString(), color: const Color(0xFF8FB9E4)),
                      const SizedBox(width: 6),
                      _BoardTag('ALVO ' + _boardInt(view['lastTarget']).toString()),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (!finished && isMyTurn) ...[
            const SizedBox(height: 12),
            _BoardPanel(
              accent: const Color(0xFF8EBE91),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('ESCOLHA DO GRUPO', style: TextStyle(color: Color(0xFF8EBE91), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                  const SizedBox(height: 8),
                  _BoardAction(
                    label: 'Rota segura · alvo ' + difficulty.toString() + ' · 1 relíquia',
                    enabled: canExplore,
                    onPressed: () => onAction({'kind': 'explore', 'route': 'safe'}),
                  ),
                  const SizedBox(height: 7),
                  _BoardAction(
                    label: 'Atalho arriscado · alvo ' + (difficulty + 2).toString() + ' · 2 relíquias',
                    secondary: true,
                    enabled: canExplore,
                    onPressed: () => onAction({'kind': 'explore', 'route': 'daring'}),
                  ),
                  if (canPrepare) ...[
                    const SizedBox(height: 7),
                    _BoardAction(
                      label: 'Preparar bússola · gastar 1 e ganhar +2',
                      secondary: true,
                      onPressed: () => onAction({'kind': 'prepare'}),
                    ),
                  ],
                  if (canRest) ...[
                    const SizedBox(height: 7),
                    _BoardAction(
                      label: 'Descansar · gastar 2 provisões e recuperar 2 vitalidades',
                      secondary: true,
                      onPressed: () => onAction({'kind': 'rest'}),
                    ),
                  ],
                  const SizedBox(height: 6),
                  const Text('Cada tentativa consome 1 provisão. Se falhar, a equipe perde vitalidade; use a bússola para melhorar um teste.',
                    style: TextStyle(color: _boardMuted, fontSize: 9, height: 1.4)),
                ],
              ),
            ),
          ] else if (!finished && !isMyTurn) ...[
            const SizedBox(height: 12),
            _BoardPanel(child: Text('A equipe aguarda a decisão de ' + _boardString(view['currentPlayerName']) + '.',
              style: const TextStyle(color: _boardMuted, fontSize: 10))),
          ],
          if (finished) ...[
            const SizedBox(height: 12),
            _BoardPanel(
              accent: won ? const Color(0xFF8EBE91) : const Color(0xFFE58E80),
              child: Column(
                children: [
                  Icon(won ? Icons.emoji_events_rounded : Icons.flag_rounded,
                    color: won ? _boardGold : const Color(0xFFE58E80), size: 42),
                  const SizedBox(height: 6),
                  Text(_boardString(view['winnerText']),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: _boardPaper, fontSize: 19, fontWeight: FontWeight.w900)),
                  Text('Relíquias recuperadas: ' + _boardInt(view['relics']).toString(),
                    style: const TextStyle(color: _boardGold, fontSize: 10, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          _BoardPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('MEMBROS DA EXPEDIÇÃO', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                const SizedBox(height: 8),
                for (final player in players)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Row(
                      children: [
                        Icon(player['isCurrent'] == true ? Icons.radio_button_checked : Icons.circle_outlined,
                          color: player['isCurrent'] == true ? _boardGold : _boardMuted, size: 15),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_boardString(player['name']),
                          style: TextStyle(color: player['isCurrent'] == true ? _boardPaper : _boardMuted,
                            fontSize: 10, fontWeight: player['isCurrent'] == true ? FontWeight.w900 : FontWeight.w600))),
                        if (player['isMe'] == true) const _BoardTag('VOCÊ', color: Color(0xFF8FB9E4)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ImperioUrbanoView extends StatefulWidget {
  const ImperioUrbanoView({super.key, required this.view, required this.onAction});
  final Map<String, Object?> view;
  final void Function(Map<String, Object?> action) onAction;

  @override
  State<ImperioUrbanoView> createState() => _ImperioUrbanoViewState();
}

class _ImperioUrbanoViewState extends State<ImperioUrbanoView> {
  int _buildChoice = 0;

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final tiles = _boardMaps(view['tiles']);
    final players = _boardMaps(view['players'])
      ..sort((a, b) => _boardInt(b['netWorth']).compareTo(_boardInt(a['netWorth'])));
    final assets = _boardMaps(view['myAssets']);
    final current = view['isMyTurn'] == true;
    final phase = _boardString(view['phase']);
    final finished = phase == 'finished';
    final canRoll = view['canRoll'] == true;
    final canBuy = view['canBuy'] == true;
    final canEnd = view['canEndTurn'] == true;
    final dice = _boardInts(view['dice']);
    final round = _boardInt(view['round'], 1);
    final roundLimit = _boardInt(view['roundLimit'], 8);
    final selectedAsset = assets.isEmpty ? null : assets[_buildChoice.clamp(0, assets.length - 1).toInt()];
    final buildCost = _boardInt(view['buildCost'], 80) +
        (_boardInt(selectedAsset?['houses']) * 40);

    return _BoardScaffold(
      title: 'Império Urbano',
      eyebrow: 'Compra, aluguel e estratégia · 2–6 jogadores',
      trailing: _BoardTag('Ciclo ' + round.toString() + ' / ' + roundLimit.toString()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BoardPanel(
            accent: const Color(0xFF8FB9E4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(finished ? 'A cidade tem um novo magnata' :
                        (current ? 'Seu turno' : 'Vez de ' + _boardString(view['currentPlayerName'])),
                        style: const TextStyle(color: _boardPaper, fontSize: 17, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text('Seu caixa: ' + _boardInt(view['myMoney']).toString() +
                        ' moedas · Patrimônio: ' + _boardInt(view['myNetWorth']).toString(),
                        style: const TextStyle(color: _boardMuted, fontSize: 10)),
                    ],
                  ),
                ),
                const Icon(Icons.account_balance_rounded, color: _boardGold, size: 34),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _BoardPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('TABULEIRO DA CIDADE', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.3)),
                    const Spacer(),
                    Text('24 CASAS', style: TextStyle(color: _boardMuted.withValues(alpha: .8), fontSize: 8, fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: tiles.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    childAspectRatio: .94,
                  ),
                  itemBuilder: (context, index) {
                    final tile = tiles[index];
                    final isProperty = tile['isProperty'] == true;
                    final color = _groupColor(_boardString(tile['group']));
                    final occupants = players.where((player) => player['position'] == index && player['bankrupt'] != true).toList();
                    final owner = _boardString(tile['ownerName']);
                    return Container(
                      padding: const EdgeInsets.fromLTRB(6, 7, 6, 6),
                      decoration: BoxDecoration(
                        color: occupants.any((player) => player['isMe'] == true)
                            ? const Color(0xFF4B4639)
                            : const Color(0xFF26364B),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: occupants.isNotEmpty ? _boardGold :
                            (isProperty ? color.withValues(alpha: .8) : const Color(0xFF46576D)),
                          width: occupants.isNotEmpty ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(index.toString().padLeft(2, '0'),
                                style: TextStyle(color: isProperty ? color : _boardMuted, fontSize: 7, fontWeight: FontWeight.w900))),
                              if (occupants.isNotEmpty)
                                Text(occupants.map((p) => _boardString(p['name']).isEmpty ? '?' : _boardString(p['name']).substring(0, 1).toUpperCase()).join(),
                                  style: const TextStyle(color: _boardGold, fontSize: 8, fontWeight: FontWeight.w900)),
                            ],
                          ),
                          const Spacer(),
                          Text(_boardString(tile['name']), maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: _boardPaper, fontSize: 8, fontWeight: FontWeight.w800, height: 1.05)),
                          const SizedBox(height: 4),
                          Text(
                            isProperty
                              ? (_boardInt(tile['price']).toString() + ' moedas')
                              : _tileLabel(_boardString(tile['type'])),
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: isProperty ? color : _boardMuted, fontSize: 7, fontWeight: FontWeight.w700)),
                          if (owner.isNotEmpty)
                            Text(owner, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Color(0xFF8EBE91), fontSize: 6, fontWeight: FontWeight.w800)),
                          if (_boardInt(tile['houses']) > 0)
                            Text('MELHORIAS ' + _boardInt(tile['houses']).toString(),
                              style: const TextStyle(color: _boardGold, fontSize: 6, fontWeight: FontWeight.w900)),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _BoardPanel(
            accent: const Color(0xFF8FB9E4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ÚLTIMO ACONTECIMENTO', style: TextStyle(color: Color(0xFF8FB9E4), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                const SizedBox(height: 6),
                Text(_boardString(view['result']), style: const TextStyle(color: _boardPaper, fontSize: 11, height: 1.4)),
                if (dice.length == 2 && dice[0] > 0) ...[
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      _BoardTag('DADO ' + dice[0].toString()),
                      const SizedBox(width: 6),
                      _BoardTag('DADO ' + dice[1].toString()),
                      const SizedBox(width: 8),
                      Text('TOTAL ' + (dice[0] + dice[1]).toString(),
                        style: const TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (canRoll) ...[
            const SizedBox(height: 11),
            _BoardAction(label: 'Lançar os dados', onPressed: () => widget.onAction({'kind': 'roll'})),
          ],
          if (canBuy) ...[
            const SizedBox(height: 11),
            _BoardPanel(
              accent: const Color(0xFF8EBE91),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('OPORTUNIDADE DE COMPRA', style: TextStyle(color: Color(0xFF8EBE91), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                  const SizedBox(height: 5),
                  Text(_boardString(_boardMap(view['pendingProperty'])['name']),
                    style: const TextStyle(color: _boardPaper, fontSize: 17, fontWeight: FontWeight.w900)),
                  Text('Preço: ' + _boardInt(_boardMap(view['pendingProperty'])['price']).toString() +
                    ' moedas · Aluguel inicial: ' + _boardInt(_boardMap(view['pendingProperty'])['rent']).toString(),
                    style: const TextStyle(color: _boardMuted, fontSize: 10)),
                  const SizedBox(height: 10),
                  _BoardAction(label: 'Comprar propriedade', onPressed: () => widget.onAction({'kind': 'buy'})),
                  const SizedBox(height: 7),
                  _BoardAction(label: 'Passar a compra', secondary: true, onPressed: () => widget.onAction({'kind': 'pass'})),
                ],
              ),
            ),
          ],
          if (canEnd && assets.isNotEmpty) ...[
            const SizedBox(height: 11),
            _BoardPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('MELHORIAS DA CIDADE', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                  const SizedBox(height: 6),
                  _BoardChoice(
                    label: 'Sua propriedade',
                    value: _buildChoice,
                    options: [
                      for (final asset in assets)
                        _boardString(asset['name']) + ' · nível ' + _boardInt(asset['houses']).toString(),
                    ],
                    onChanged: (value) => setState(() => _buildChoice = value),
                  ),
                  const SizedBox(height: 8),
                  _BoardAction(
                    label: 'Construir melhoria · ' + buildCost.toString() + ' moedas',
                    secondary: true,
                    enabled: view['canBuild'] == true && selectedAsset != null,
                    onPressed: selectedAsset == null ? null : () => widget.onAction({'kind': 'build', 'tile': selectedAsset['index']}),
                  ),
                ],
              ),
            ),
          ],
          if (canEnd) ...[
            const SizedBox(height: 11),
            _BoardAction(label: 'Encerrar turno', onPressed: () => widget.onAction({'kind': 'end_turn'})),
          ] else if (!current && !finished) ...[
            const SizedBox(height: 11),
            _BoardPanel(child: Text('Aguarde o movimento de ' + _boardString(view['currentPlayerName']) + '.',
              style: const TextStyle(color: _boardMuted, fontSize: 10))),
          ],
          const SizedBox(height: 12),
          _BoardPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('PATRIMÔNIO DOS JOGADORES', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                const SizedBox(height: 8),
                for (var index = 0; index < players.length; index++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 24, height: 24, alignment: Alignment.center,
                          decoration: BoxDecoration(color: index == 0 ? _boardGold : const Color(0xFF35465C), borderRadius: BorderRadius.circular(7)),
                          child: Text((index + 1).toString(), style: TextStyle(color: index == 0 ? _boardInk : _boardPaper, fontSize: 9, fontWeight: FontWeight.w900)),
                        ),
                        const SizedBox(width: 9),
                        Expanded(child: Text(_boardString(players[index]['name']) +
                          (players[index]['bankrupt'] == true ? ' · FALÊNCIA' : ''),
                          style: const TextStyle(color: _boardPaper, fontSize: 10, fontWeight: FontWeight.w800))),
                        Text(_boardInt(players[index]['netWorth']).toString() + ' moedas',
                          style: const TextStyle(color: _boardGold, fontSize: 10, fontWeight: FontWeight.w900)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (finished) ...[
            const SizedBox(height: 11),
            _BoardPanel(
              accent: const Color(0xFF8EBE91),
              child: Column(
                children: [
                  const Icon(Icons.emoji_events_rounded, color: _boardGold, size: 38),
                  const SizedBox(height: 5),
                  Text(_boardString(view['winnerName']), style: const TextStyle(color: _boardPaper, fontSize: 20, fontWeight: FontWeight.w900)),
                  const Text('Conquistou o maior patrimônio da cidade.', style: TextStyle(color: _boardMuted, fontSize: 10)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _groupColor(String group) {
    switch (group) {
      case 'Bronze': return const Color(0xFFD49A6A);
      case 'Azul': return const Color(0xFF83B8E9);
      case 'Verde': return const Color(0xFF8EBE91);
      case 'Dourado': return _boardGold;
      case 'Violeta': return const Color(0xFFB79BE7);
      case 'Coral': return const Color(0xFFE58E80);
      case 'Estações': return const Color(0xFF9BB9C6);
      default: return _boardMuted;
    }
  }

  String _tileLabel(String type) {
    switch (type) {
      case 'start': return 'SALÁRIO +200';
      case 'tax': return 'TAXA';
      case 'chance': return 'EVENTO';
      case 'fund': return 'CRÉDITO';
      default: return 'ESPECIAL';
    }
  }
}



class ForcaCooperativaView extends StatelessWidget {
  const ForcaCooperativaView({super.key, required this.view, required this.onAction});
  final Map<String, Object?> view;
  final void Function(Map<String, Object?> action) onAction;

  @override
  Widget build(BuildContext context) {
    const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    final players = _boardMaps(view['players']);
    final visible = (view['maskedWord'] as List?)?.map((value) => value?.toString() ?? '').toList() ?? const <String>[];
    final used = (view['usedLetters'] as List?)?.whereType<String>().toSet() ?? <String>{};
    final mistakes = _boardInt(view['mistakes']);
    final maxMistakes = _boardInt(view['maxMistakes'], 8);
    final finished = view['phase'] == 'finished';
    final won = view['won'] == true;
    final isMyTurn = view['isMyTurn'] == true;
    final scorePlayers = _boardMaps(players)..sort((a, b) => _boardInt(b['score']).compareTo(_boardInt(a['score'])));

    return _BoardScaffold(
      title: 'Forca Cooperativa',
      eyebrow: 'Palavras e estratégia · 2–8 jogadores',
      trailing: _BoardTag('Equipe unida'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BoardPanel(
            accent: const Color(0xFF8FB9E4),
            child: Row(
              children: [
                const Icon(Icons.groups_rounded, color: Color(0xFF8FB9E4), size: 27),
                const SizedBox(width: 9),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(finished ? (won ? 'Palavra descoberta!' : 'As tentativas terminaram') :
                      (isMyTurn ? 'Sua vez de escolher' : 'Vez de ' + _boardString(view['currentPlayerName'])),
                      style: const TextStyle(color: _boardPaper, fontSize: 16, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 3),
                    const Text('Todos tentam descobrir a mesma palavra, alternando as letras.',
                      style: TextStyle(color: _boardMuted, fontSize: 10, height: 1.35)),
                  ],
                )),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _BoardPanel(
            padding: const EdgeInsets.all(8),
            child: SizedBox(
              height: 118,
              child: CustomPaint(
                size: const Size(double.infinity, 118),
                painter: _GroupHangmanPainter(mistakes: mistakes, maxMistakes: maxMistakes),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _BoardPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _BoardTag(_boardString(view['category'])),
                    const Spacer(),
                    Text('ERROS $mistakes / $maxMistakes',
                      style: TextStyle(color: mistakes >= maxMistakes - 2 ? const Color(0xFFE58E80) : _boardMuted, fontSize: 8, fontWeight: FontWeight.w900)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(_boardString(view['hint']), style: const TextStyle(color: _boardPaper, fontSize: 12, height: 1.4)),
                const SizedBox(height: 15),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 4,
                  runSpacing: 9,
                  children: [
                    for (final letter in visible)
                      SizedBox(
                        width: 25,
                        child: Container(
                          padding: const EdgeInsets.only(bottom: 5),
                          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: _boardGold, width: 2))),
                          child: Text(letter, textAlign: TextAlign.center,
                            style: const TextStyle(color: _boardPaper, fontSize: 17, fontWeight: FontWeight.w900)),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (!finished) ...[
            _BoardPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('ESCOLHA UMA LETRA', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 5,
                    runSpacing: 6,
                    children: [
                      for (final letter in alphabet.split(''))
                        Material(
                          color: used.contains(letter) ? const Color(0xFF35465C) : const Color(0xFF293C52),
                          borderRadius: BorderRadius.circular(7),
                          child: InkWell(
                            onTap: isMyTurn && !used.contains(letter)
                                ? () => onAction({'kind': 'guess', 'letter': letter})
                                : null,
                            borderRadius: BorderRadius.circular(7),
                            child: SizedBox(
                              width: 34,
                              height: 36,
                              child: Center(child: Text(letter,
                                style: TextStyle(
                                  color: used.contains(letter) ? _boardMuted : _boardPaper,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ))),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isMyTurn ? 'Cada letra aparece uma única vez. Letras repetidas ficam bloqueadas.' :
                      'Aguarde sua vez. A equipe compartilha as tentativas.',
                    style: const TextStyle(color: _boardMuted, fontSize: 9, height: 1.35),
                  ),
                ],
              ),
            ),
          ] else ...[
            _BoardPanel(
              accent: won ? const Color(0xFF8EBE91) : const Color(0xFFE58E80),
              child: Column(
                children: [
                  Icon(won ? Icons.emoji_events_rounded : Icons.lightbulb_rounded,
                    color: won ? _boardGold : const Color(0xFFE58E80), size: 40),
                  const SizedBox(height: 5),
                  Text(_boardString(view['answer']), style: const TextStyle(color: _boardPaper, fontSize: 23, fontWeight: FontWeight.w900)),
                  Text(_boardString(view['result']), textAlign: TextAlign.center,
                    style: const TextStyle(color: _boardMuted, fontSize: 10, height: 1.4)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          _BoardPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('PONTUAÇÃO DA EQUIPE', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                const SizedBox(height: 8),
                for (final player in scorePlayers)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Row(
                      children: [
                        Icon(player['isCurrent'] == true ? Icons.radio_button_checked : Icons.circle_outlined,
                          color: player['isCurrent'] == true ? _boardGold : _boardMuted, size: 14),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_boardString(player['name']),
                          style: const TextStyle(color: _boardPaper, fontSize: 10, fontWeight: FontWeight.w800))),
                        Text(_boardInt(player['score']).toString() + ' pts',
                          style: const TextStyle(color: _boardGold, fontSize: 10, fontWeight: FontWeight.w900)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _BoardPanel(child: Text(_boardString(view['result']),
            style: const TextStyle(color: _boardMuted, fontSize: 10, height: 1.4))),
        ],
      ),
    );
  }
}

class _GroupHangmanPainter extends CustomPainter {
  const _GroupHangmanPainter({required this.mistakes, required this.maxMistakes});
  final int mistakes;
  final int maxMistakes;

  @override
  void paint(Canvas canvas, Size size) {
    final wood = Paint()..color = const Color(0xFFB98C59)..strokeWidth = 5..strokeCap = StrokeCap.round;
    final line = Paint()..color = const Color(0xFFE9DCC6)..strokeWidth = 3..strokeCap = StrokeCap.round;
    final x = size.width * .32, base = size.height * .85;
    canvas.drawLine(Offset(x - 40, base), Offset(x + 35, base), wood);
    canvas.drawLine(Offset(x, base), Offset(x, 15), wood);
    canvas.drawLine(Offset(x, 15), Offset(size.width * .6, 15), wood);
    canvas.drawLine(Offset(size.width * .6, 15), Offset(size.width * .6, 28), wood);
    if (mistakes >= 1) canvas.drawCircle(Offset(size.width * .6, 41), 11, line..style = PaintingStyle.stroke);
    if (mistakes >= 2) canvas.drawLine(Offset(size.width * .6, 52), Offset(size.width * .6, 78), line);
    if (mistakes >= 3) canvas.drawLine(Offset(size.width * .6, 59), Offset(size.width * .56, 75), line);
    if (mistakes >= 4) canvas.drawLine(Offset(size.width * .6, 59), Offset(size.width * .64, 75), line);
    if (mistakes >= 5) canvas.drawLine(Offset(size.width * .6, 77), Offset(size.width * .56, 99), line);
    if (mistakes >= 6) canvas.drawLine(Offset(size.width * .6, 77), Offset(size.width * .64, 99), line);
    if (mistakes >= 7) {
      canvas.drawCircle(Offset(size.width * .6, 20), 17, Paint()..color = const Color(0xFFE17C67).withValues(alpha: .15));
    }
    for (var i = 0; i < maxMistakes; i++) {
      canvas.drawCircle(Offset(size.width * .79 + (i % 4) * 16, 39 + (i ~/ 4) * 17), 4,
        Paint()..color = i < mistakes ? const Color(0xFFE17C67) : const Color(0xFF617389));
    }
  }

  @override
  bool shouldRepaint(covariant _GroupHangmanPainter oldDelegate) =>
      oldDelegate.mistakes != mistakes || oldDelegate.maxMistakes != maxMistakes;
}


class QuizClassicoView extends StatelessWidget {
  const QuizClassicoView({super.key, required this.view, required this.onAction});
  final Map<String, Object?> view;
  final void Function(Map<String, Object?> action) onAction;

  @override
  Widget build(BuildContext context) {
    final players = _boardMaps(view['players'])
      ..sort((a, b) => _boardInt(b['score']).compareTo(_boardInt(a['score'])));
    final options = (view['options'] as List?)?.whereType<String>().toList() ?? const <String>[];
    final round = _boardInt(view['round'], 1);
    final total = _boardInt(view['totalRounds'], 10);
    final phase = _boardString(view['phase']);
    final reveal = phase == 'reveal' || phase == 'finished';
    final finished = phase == 'finished';
    final hasAnswered = view['hasAnswered'] == true;
    final canAdvance = view['canAdvance'] == true;
    final correctAnswer = view['correctAnswer'] is num ? (view['correctAnswer'] as num).toInt() : -1;
    final myAnswer = view['myAnswer'] is num ? (view['myAnswer'] as num).toInt() : -1;

    return _BoardScaffold(
      title: 'Quiz Clássico',
      eyebrow: 'Conhecimento e velocidade · 2–8 jogadores',
      trailing: _BoardTag('Pergunta $round / $total'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BoardPanel(
            accent: const Color(0xFFE9A854),
            child: Row(
              children: [
                const Icon(Icons.quiz_rounded, color: Color(0xFFFFD477), size: 30),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(finished ? 'Desafio concluído' : reveal ? 'Hora da correção' : 'Valendo pontos!',
                        style: const TextStyle(color: _boardPaper, fontSize: 17, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text('Todos recebem a mesma pergunta e respondem em seus próprios celulares.',
                        style: const TextStyle(color: _boardMuted, fontSize: 10, height: 1.35)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _BoardTag(_boardString(view['category'])),
              const Spacer(),
              Text('RODADA $round DE $total', style: const TextStyle(color: _boardGold, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1)),
            ],
          ),
          const SizedBox(height: 8),
          _BoardPanel(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.lightbulb_outline_rounded, color: _boardGold, size: 18),
                    const SizedBox(width: 6),
                    const Text('PERGUNTA', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                    const Spacer(),
                    Text('+100 PTS', style: const TextStyle(color: _boardMuted, fontSize: 8, fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 11),
                Text(_boardString(view['prompt']),
                  style: const TextStyle(color: _boardPaper, fontSize: 17, height: 1.35, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          for (var index = 0; index < options.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _BoardAction(
                label: String.fromCharCode(65 + index) + '  ·  ' + options[index] +
                    (reveal && index == correctAnswer ? '  ✓' : (reveal && index == myAnswer ? '  ×' : '')),
                enabled: !reveal && !hasAnswered,
                secondary: reveal ? index != correctAnswer : hasAnswered,
                onPressed: () => onAction({'kind': 'answer', 'choice': index}),
              ),
            ),
          if (hasAnswered && !reveal) ...[
            const SizedBox(height: 2),
            const _BoardPanel(
              accent: Color(0xFF8EBE91),
              child: Row(children: [
                Icon(Icons.check_circle_rounded, color: Color(0xFF8EBE91), size: 19),
                SizedBox(width: 8),
                Expanded(child: Text('Resposta enviada. Aguarde os outros participantes.', style: TextStyle(color: _boardPaper, fontSize: 10))),
              ]),
            ),
          ],
          if (reveal) ...[
            const SizedBox(height: 5),
            _BoardPanel(
              accent: const Color(0xFF8EBE91),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(finished ? 'RESULTADO FINAL' : 'RESPOSTA CORRETA',
                    style: const TextStyle(color: Color(0xFF8EBE91), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
                  const SizedBox(height: 5),
                  Text(correctAnswer >= 0 && correctAnswer < options.length ? options[correctAnswer] : '',
                    style: const TextStyle(color: _boardPaper, fontSize: 16, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 5),
                  Text(_boardString(view['fact']), style: const TextStyle(color: _boardMuted, fontSize: 10, height: 1.4)),
                  const SizedBox(height: 7),
                  Text(_boardString(view['result']), style: const TextStyle(color: _boardPaper, fontSize: 10)),
                ],
              ),
            ),
            if (canAdvance) ...[
              const SizedBox(height: 11),
              _BoardAction(
                label: finished ? 'Partida encerrada' : round >= total ? 'Ver classificação final' : 'Próxima pergunta',
                enabled: !finished,
                onPressed: () => onAction({'kind': 'advance'}),
              ),
            ] else if (!finished) ...[
              const SizedBox(height: 9),
              const _BoardPanel(child: Text('Aguarde o anfitrião liberar a próxima pergunta.',
                style: TextStyle(color: _boardMuted, fontSize: 10))),
            ],
          ],
          const SizedBox(height: 12),
          _BoardPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('PLACAR DA PARTIDA', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                const SizedBox(height: 8),
                for (var index = 0; index < players.length; index++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 23, height: 23, alignment: Alignment.center,
                          decoration: BoxDecoration(color: index == 0 ? _boardGold : const Color(0xFF35465C), borderRadius: BorderRadius.circular(7)),
                          child: Text((index + 1).toString(), style: TextStyle(color: index == 0 ? _boardInk : _boardPaper, fontSize: 9, fontWeight: FontWeight.w900)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_boardString(players[index]['name']),
                          style: const TextStyle(color: _boardPaper, fontSize: 10, fontWeight: FontWeight.w800))),
                        if (!reveal)
                          Text(players[index]['hasAnswered'] == true ? 'ENVIADA' : 'PENSANDO',
                            style: const TextStyle(color: _boardMuted, fontSize: 7, fontWeight: FontWeight.w900)),
                        if (reveal && players[index]['correct'] == true)
                          const Icon(Icons.check_circle_rounded, color: Color(0xFF8EBE91), size: 15),
                        Text(_boardInt(players[index]['score']).toString() + ' pts',
                          style: const TextStyle(color: _boardGold, fontSize: 10, fontWeight: FontWeight.w900)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (finished) ...[
            const SizedBox(height: 10),
            _BoardPanel(
              accent: const Color(0xFF8EBE91),
              child: Column(
                children: [
                  const Icon(Icons.emoji_events_rounded, color: _boardGold, size: 38),
                  const SizedBox(height: 5),
                  Text(players.isEmpty ? 'Partida concluída' : _boardString(players.first['name']),
                    style: const TextStyle(color: _boardPaper, fontSize: 19, fontWeight: FontWeight.w900)),
                  const Text('Vencedor do Quiz Clássico', style: TextStyle(color: _boardMuted, fontSize: 10)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}


class PerfilSecretoView extends StatefulWidget {
  const PerfilSecretoView({super.key, required this.view, required this.onAction});
  final Map<String, Object?> view;
  final void Function(Map<String, Object?> action) onAction;

  @override
  State<PerfilSecretoView> createState() => _PerfilSecretoViewState();
}

class _PerfilSecretoViewState extends State<PerfilSecretoView> {
  final TextEditingController _guessController = TextEditingController();

  @override
  void dispose() {
    _guessController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final players = _boardMaps(view['players'])
      ..sort((a, b) => _boardInt(b['score']).compareTo(_boardInt(a['score'])));
    final revealed = _boardMaps(view['revealedClues']);
    final available = _boardInts(view['availableClueNumbers']);
    final round = _boardInt(view['round'], 1);
    final totalRounds = _boardInt(view['totalRounds'], 2);
    final count = _boardInt(view['revealedClueCount']);
    final pendingNumber = _boardInt(view['pendingClueNumber']);
    final pendingText = _boardString(view['pendingClueText']);
    final activeName = _boardString(view['activePlayerName']);
    final readerName = _boardString(view['readerName']);
    final answer = _boardString(view['answer']);
    final imageUrl = _boardString(view['imageUrl']);
    final roundDone = view['phase'] == 'round_finished' || view['phase'] == 'finished';
    final matchDone = view['phase'] == 'finished';
    final isReader = view['isReader'] == true;
    final isMyTurn = view['isMyTurn'] == true;
    final canChooseClue = view['canChooseClue'] == true;
    final canGuess = view['canGuess'] == true;
    final canAdvance = view['canAdvance'] == true;
    final guessPoints = (20 - count).clamp(0, 20);
    final category = _boardString(view['category'], 'PERFIL');
    final theme = _boardString(view['theme'], 'ARQUIVO ESPECIAL');

    return _BoardScaffold(
      title: 'Perfil Secreto',
      eyebrow: 'DEDUÇÃO · 20 PISTAS · 2–8 JOGADORES',
      trailing: _BoardTag('RODADA ' + round.toString() + '/' + totalRounds.toString()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(17, 17, 17, 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(21),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF17243A), Color(0xFF263951), Color(0xFF4A3D4B)],
              ),
              border: Border.all(color: const Color(0xFFD3B16F).withValues(alpha: .55)),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: .25), blurRadius: 22, offset: const Offset(0, 10)),
                BoxShadow(color: const Color(0xFFD3B16F).withValues(alpha: .09), blurRadius: 28, spreadRadius: 1),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -7,
                  top: -11,
                  child: Icon(Icons.fingerprint_rounded, size: 102, color: Colors.white.withValues(alpha: .055)),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD3B16F).withValues(alpha: .15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFD3B16F).withValues(alpha: .4)),
                          ),
                          child: Text(category, style: const TextStyle(color: Color(0xFFF0D79F), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(theme, textAlign: TextAlign.right,
                          style: const TextStyle(color: Color(0xFFB8C3D0), fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 1.1))),
                      ],
                    ),
                    const SizedBox(height: 17),
                    Text(
                      matchDone ? 'Arquivo encerrado' : (roundDone ? 'Mistério resolvido' : (isReader ? 'Você é o mediador' : (isMyTurn ? 'Sua vez de jogar' : 'Aguarde sua vez'))),
                      style: const TextStyle(color: Color(0xFFF4EBDD), fontSize: 23, fontWeight: FontWeight.w900, height: 1.08),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      matchDone
                          ? 'Cada participante já mediou uma carta.'
                          : (roundDone
                              ? 'O perfil foi revelado. Confira a pontuação desta carta.'
                              : (isReader
                                  ? 'Leia a pista escolhida pelo jogador da vez. Sua resposta fica protegida neste aparelho.'
                                  : (isMyTurn
                                      ? 'Escolha um número ainda livre. Uma pista por vez; quanto menos usar, mais você pontua.'
                                      : 'O mediador é ' + readerName + '. A próxima jogada é de ' + activeName + '.'))),
                      style: const TextStyle(color: Color(0xFFC4CED8), fontSize: 11, height: 1.45),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('PISTAS REVELADAS', style: TextStyle(color: Color(0xFFB8C3D0), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1)),
                              const SizedBox(height: 5),
                              Text(count.toString() + ' / 20', style: const TextStyle(color: Color(0xFFFFD98C), fontSize: 18, fontWeight: FontWeight.w900)),
                            ],
                          ),
                        ),
                        if (!roundDone && !isReader)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('SE ACERTAR AGORA', style: TextStyle(color: Color(0xFFB8C3D0), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: .8)),
                              const SizedBox(height: 5),
                              Text(guessPoints.toString() + ' PTS', style: const TextStyle(color: Color(0xFFFFD98C), fontSize: 18, fontWeight: FontWeight.w900)),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 11),
                    Row(
                      children: [
                        for (var index = 0; index < 20; index++)
                          Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 240),
                              height: 5,
                              margin: EdgeInsets.only(right: index == 19 ? 0 : 3),
                              decoration: BoxDecoration(
                                color: index < count ? const Color(0xFFFFD98C) : Colors.white.withValues(alpha: .13),
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 13),
          if (pendingNumber > 0)
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              switchInCurve: Curves.easeOutCubic,
              child: Container(
                key: ValueKey('clue-' + pendingNumber.toString()),
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2E9D8),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFD0B57D), width: 1.2),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: .22), blurRadius: 16, offset: const Offset(0, 7)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.article_rounded, color: Color(0xFF725A39), size: 17),
                        const SizedBox(width: 7),
                        const Text('PISTA REVELADA', style: TextStyle(color: Color(0xFF725A39), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.3)),
                        const Spacer(),
                        Text('#' + pendingNumber.toString().padLeft(2, '0'),
                          style: const TextStyle(color: Color(0xFF725A39), fontSize: 10, fontWeight: FontWeight.w900)),
                      ],
                    ),
                    const SizedBox(height: 11),
                    Text(pendingText, style: const TextStyle(color: Color(0xFF263243), fontSize: 15, height: 1.42, fontWeight: FontWeight.w700)),
                    if (!roundDone && !isReader && !isMyTurn)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text('Palpite de ' + activeName + ' em andamento',
                          style: const TextStyle(color: Color(0xFF806E55), fontSize: 9, fontWeight: FontWeight.w800)),
                      ),
                  ],
                ),
              ),
            )
          else
            _BoardPanel(
              accent: const Color(0xFFD3B16F),
              child: Row(
                children: [
                  const Icon(Icons.lightbulb_outline_rounded, color: Color(0xFFD3B16F), size: 21),
                  const SizedBox(width: 10),
                  Expanded(child: Text(
                    isReader ? 'Aguarde a pessoa da vez escolher um número de pista.' : 'Ainda não há pista aberta. Escolha um número para começar.',
                    style: const TextStyle(color: _boardPaper, fontSize: 11, height: 1.4),
                  )),
                ],
              ),
            ),
          const SizedBox(height: 12),
          if (!roundDone && isReader)
            _BoardPanel(
              accent: const Color(0xFFD3B16F),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('SUA CARTA · NÃO MOSTRE A RESPOSTA', style: TextStyle(color: Color(0xFFD3B16F), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                  const SizedBox(height: 7),
                  Text(answer, style: const TextStyle(color: _boardPaper, fontSize: 19, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 5),
                  const Text('Leia somente a pista escolhida. Cada pista lida vale 1 ponto para você; quem acertar recebe os pontos que sobraram.',
                    style: TextStyle(color: _boardMuted, fontSize: 10, height: 1.45)),
                ],
              ),
            ),
          if (!roundDone && canChooseClue) ...[
            const SizedBox(height: 12),
            _BoardPanel(
              accent: const Color(0xFFD3B16F),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('ESCOLHA UMA PISTA', style: TextStyle(color: Color(0xFFD3B16F), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                  const SizedBox(height: 5),
                  const Text('Os números podem ser escolhidos em qualquer ordem. Cada um só pode ser usado uma vez.',
                    style: TextStyle(color: _boardMuted, fontSize: 10, height: 1.4)),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: available.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 5,
                      crossAxisSpacing: 7,
                      mainAxisSpacing: 7,
                      childAspectRatio: 1.45,
                    ),
                    itemBuilder: (context, index) {
                      final number = available[index];
                      return Material(
                        color: const Color(0xFF2C3B50),
                        borderRadius: BorderRadius.circular(9),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(9),
                          onTap: () => widget.onAction({'kind': 'reveal_clue', 'number': number}),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(color: const Color(0xFFD3B16F).withValues(alpha: .5)),
                              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .14), blurRadius: 5, offset: const Offset(0, 2))],
                            ),
                            child: Text(number.toString().padLeft(2, '0'),
                              style: const TextStyle(color: Color(0xFFFFD98C), fontSize: 13, fontWeight: FontWeight.w900)),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
          if (!roundDone && canGuess) ...[
            const SizedBox(height: 12),
            _BoardPanel(
              accent: const Color(0xFF9AC7B1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('QUAL É O PERFIL?', style: TextStyle(color: Color(0xFF9AC7B1), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                  const SizedBox(height: 7),
                  TextField(
                    controller: _guessController,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    maxLength: 80,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _sendGuess(),
                    style: const TextStyle(color: _boardPaper, fontSize: 13, fontWeight: FontWeight.w700),
                    decoration: InputDecoration(
                      hintText: 'Digite seu palpite',
                      hintStyle: const TextStyle(color: _boardMuted, fontSize: 11),
                      counterText: '',
                      filled: true,
                      fillColor: const Color(0xFF26364B),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 9),
                  _BoardAction(
                    label: 'Confirmar palpite',
                    enabled: _guessController.text.trim().isNotEmpty,
                    onPressed: _sendGuess,
                  ),
                  const SizedBox(height: 6),
                  const Text('Uma tentativa por turno. Se errar, a vez passa para a próxima pessoa.',
                    style: TextStyle(color: _boardMuted, fontSize: 9, height: 1.4)),
                ],
              ),
            ),
          ],
          if (!roundDone && !isReader && !isMyTurn)
            _BoardPanel(
              child: Row(
                children: [
                  const Icon(Icons.hourglass_top_rounded, color: _boardGold, size: 19),
                  const SizedBox(width: 8),
                  Expanded(child: Text(
                    pendingNumber > 0
                        ? 'Aguardando ' + activeName + ' enviar o palpite.'
                        : 'Agora é a vez de ' + activeName + ' escolher uma pista.',
                    style: const TextStyle(color: _boardMuted, fontSize: 10, height: 1.4),
                  )),
                ],
              ),
            ),
          if (revealed.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                  childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  collapsedBackgroundColor: const Color(0xFF1B293D),
                  backgroundColor: const Color(0xFF1B293D),
                  collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  iconColor: _boardGold,
                  collapsedIconColor: _boardGold,
                  title: Text('HISTÓRICO · ' + revealed.length.toString() + ' PISTAS',
                    style: const TextStyle(color: _boardPaper, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
                  children: [
                    for (final clue in revealed)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: const Color(0xFF26364B), borderRadius: BorderRadius.circular(9)),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_boardInt(clue['number']).toString().padLeft(2, '0'),
                              style: const TextStyle(color: _boardGold, fontSize: 10, fontWeight: FontWeight.w900)),
                            const SizedBox(width: 10),
                            Expanded(child: Text(_boardString(clue['text']),
                              style: const TextStyle(color: _boardPaper, fontSize: 10, height: 1.4))),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          if (roundDone) ...[
            const SizedBox(height: 12),
            _BoardPanel(
              accent: const Color(0xFF9AC7B1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('PERFIL REVELADO', style: TextStyle(color: Color(0xFF9AC7B1), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                  const SizedBox(height: 5),
                  Text(answer, style: const TextStyle(color: _boardPaper, fontSize: 22, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Text(_boardString(view['result']), style: const TextStyle(color: _boardMuted, fontSize: 10, height: 1.45)),
                  if (imageUrl.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(13),
                      child: Image.network(
                        imageUrl,
                        width: double.infinity,
                        height: 165,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          height: 90,
                          color: const Color(0xFF26364B),
                          alignment: Alignment.center,
                          child: const Icon(Icons.image_not_supported_outlined, color: _boardMuted, size: 25),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text('IMAGEM DE REFERÊNCIA · APARECE APÓS A RESPOSTA',
                      style: TextStyle(color: _boardMuted, fontSize: 7, fontWeight: FontWeight.w800, letterSpacing: .8)),
                  ],
                ],
              ),
            ),
            if (canAdvance) ...[
              const SizedBox(height: 12),
              _BoardAction(
                label: round >= totalRounds ? 'Ver resultado final' : 'Próximo perfil',
                onPressed: () => widget.onAction({'kind': 'advance'}),
              ),
            ] else if (!matchDone) ...[
              const SizedBox(height: 10),
              _BoardPanel(child: Text('Aguarde o anfitrião iniciar a próxima carta.',
                style: const TextStyle(color: _boardMuted, fontSize: 10))),
            ],
          ],
          const SizedBox(height: 13),
          _BoardPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('PONTUAÇÃO DA MESA', style: TextStyle(color: _boardGold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                const SizedBox(height: 8),
                for (var index = 0; index < players.length; index++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: Row(
                      children: [
                        Container(
                          width: 25,
                          height: 25,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: index == 0 ? _boardGold : const Color(0xFF35465C),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text((index + 1).toString(),
                            style: TextStyle(color: index == 0 ? _boardInk : _boardPaper, fontSize: 9, fontWeight: FontWeight.w900)),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_boardString(players[index]['name']),
                                style: const TextStyle(color: _boardPaper, fontSize: 11, fontWeight: FontWeight.w800)),
                              if (!matchDone)
                                Text(
                                  players[index]['isReader'] == true
                                      ? 'MEDIADOR'
                                      : (players[index]['isActive'] == true ? 'NA VEZ' : 'PARTICIPANTE'),
                                  style: TextStyle(
                                    color: players[index]['isReader'] == true ? _boardGold : _boardMuted,
                                    fontSize: 7,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: .7,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Text(_boardInt(players[index]['score']).toString() + ' pts',
                          style: const TextStyle(color: _boardGold, fontSize: 11, fontWeight: FontWeight.w900)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (matchDone) ...[
            const SizedBox(height: 11),
            _BoardPanel(
              accent: const Color(0xFF9AC7B1),
              child: Column(
                children: [
                  const Icon(Icons.emoji_events_rounded, color: _boardGold, size: 38),
                  const SizedBox(height: 5),
                  Text(players.isEmpty ? 'Partida encerrada' : _boardString(players.first['name']),
                    style: const TextStyle(color: _boardPaper, fontSize: 18, fontWeight: FontWeight.w900)),
                  const Text('Vencedor da classificação final', style: TextStyle(color: _boardMuted, fontSize: 10)),
                  const SizedBox(height: 5),
                  Text(_boardString(view['result']), style: const TextStyle(color: _boardMuted, fontSize: 9)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _sendGuess() {
    if (_guessController.text.trim().isEmpty) return;
    widget.onAction({'kind': 'guess', 'answer': _guessController.text.trim()});
    _guessController.clear();
    setState(() {});
  }
}

class _BoardChoice extends StatelessWidget {
  const _BoardChoice({required this.label, required this.value, required this.options, required this.onChanged});
  final String label;
  final int value;
  final List<String> options;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: const TextStyle(color: _boardMuted, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 0.8)),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(color: const Color(0xFF26384E),
                borderRadius: BorderRadius.circular(9), border: Border.all(color: const Color(0xFF596D83))),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: value.clamp(0, options.length - 1).toInt(),
                isExpanded: true,
                dropdownColor: const Color(0xFF26384E),
                style: const TextStyle(color: _boardPaper, fontSize: 11, fontWeight: FontWeight.w700),
                items: [
                  for (var index = 0; index < options.length; index++)
                    DropdownMenuItem(value: index, child: Text(options[index])),
                ],
                onChanged: (next) {
                  if (next != null) onChanged(next);
                },
              ),
            ),
          ),
        ],
      );
}

