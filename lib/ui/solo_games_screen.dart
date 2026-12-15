/// Catálogo e interfaces dos jogos de campanha solo da Turmora.
library;

import 'package:material_ui/material_ui.dart';

import '../game/solo_campaign_engines.dart';
import 'brand.dart';

enum SoloCampaignKind { dossier, expedition, council }

Widget soloCampaignPage(SoloCampaignKind kind) {
  switch (kind) {
    case SoloCampaignKind.dossier:
      return const _DossierGameScreen();
    case SoloCampaignKind.expedition:
      return const _ExpeditionGameScreen();
    case SoloCampaignKind.council:
      return const _CouncilGameScreen();
  }
}

class SoloGamesScreen extends StatelessWidget {
  const SoloGamesScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TurmoraColors.background,
      body: TurmoraBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              _SoloTopBar(onBack: () => Navigator.of(context).maybePop()),
              const SizedBox(height: 23),
              const Text('CAMPANHAS INDIVIDUAIS', style: TextStyle(color: Color(0xFFC4A66B), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 2)),
              const SizedBox(height: 9),
              const Text('Decida o rumo\nda história.', style: TextStyle(color: Color(0xFFF0E8D8), fontSize: 32, fontWeight: FontWeight.w800, height: 1.03, letterSpacing: -0.7)),
              const SizedBox(height: 10),
              const Text('Investigações, sobrevivência e estratégia. Cada campanha tem sistemas próprios, escolhas permanentes e consequências.', style: TextStyle(color: Color(0xFFB8B0A2), fontSize: 12, height: 1.5)),
              const SizedBox(height: 21),
              _CampaignCard(
                index: '01',
                category: 'INVESTIGAÇÃO CRIMINAL',
                title: 'Dossiê Véspera',
                subtitle: 'Uma morte numa estação isolada. Quatro depoimentos, registros contraditórios e evidências que precisam ser cruzadas.',
                meta: 'CASO FECHADO · DEDUÇÃO · 30–45 MIN',
                accent: const Color(0xFFC69A64),
                icon: Icons.manage_search_rounded,
                onTap: () => _open(context, const _DossierGameScreen()),
              ),
              const SizedBox(height: 13),
              _CampaignCard(
                index: '02',
                category: 'SOBREVIVÊNCIA E GESTÃO DE RECURSOS',
                title: 'Linha de Ruptura',
                subtitle: 'Após um acidente numa região remota, administre água, alimento, energia e peças para reativar o transmissor antes do prazo.',
                meta: '10 DIAS · RECURSOS · EVENTOS NARRATIVOS',
                accent: const Color(0xFF8FA69B),
                icon: Icons.landscape_rounded,
                onTap: () => _open(context, const _ExpeditionGameScreen()),
              ),
              const SizedBox(height: 13),
              _CampaignCard(
                index: '03',
                category: 'ESTRATÉGIA POLÍTICA',
                title: 'Conselho de Ferro',
                subtitle: 'Administre uma Coroa em crise. Oito anos, três medidas por crise e um reino que pode prosperar — ou ruir.',
                meta: '8 TURNOS · ECONOMIA · DIPLOMACIA · ORDEM',
                accent: const Color(0xFFB78E78),
                icon: Icons.account_balance_rounded,
                onTap: () => _open(context, const _CouncilGameScreen()),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: const Color(0xFF211D1A), borderRadius: BorderRadius.circular(15), border: Border.all(color: const Color(0xFF544638))),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.offline_bolt_outlined, color: Color(0xFFC4A66B), size: 20),
                    SizedBox(width: 10),
                    Expanded(child: Text('As campanhas são individuais e funcionam no próprio aparelho. Não precisam de sala multiplayer nem de conexão com outro jogador.', style: TextStyle(color: Color(0xFFB8B0A2), fontSize: 10.5, height: 1.45))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SoloTopBar extends StatelessWidget {
  const _SoloTopBar({required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          IconButton.filledTonal(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded),
            style: IconButton.styleFrom(foregroundColor: const Color(0xFFE9E0D1), backgroundColor: Colors.white.withValues(alpha: 0.07)),
          ),
          const SizedBox(width: 9),
          const Expanded(child: Text('TURMORA  /  MODO SOLO', style: TextStyle(color: Color(0xFFD0C5B3), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.4))),
          const Icon(Icons.wifi_off_rounded, color: Color(0xFF9CAD9D), size: 16),
          const SizedBox(width: 5),
          const Text('OFFLINE', style: TextStyle(color: Color(0xFF9CAD9D), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1)),
        ],
      );
}

class _CampaignCard extends StatelessWidget {
  const _CampaignCard({
    required this.index,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.meta,
    required this.accent,
    required this.icon,
    required this.onTap,
  });

  final String index;
  final String category;
  final String title;
  final String subtitle;
  final String meta;
  final Color accent;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFF211D1A),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: accent.withValues(alpha: 0.45)),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [accent.withValues(alpha: 0.12), const Color(0xFF211D1A), const Color(0xFF181614)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(index, style: TextStyle(color: accent, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.3)),
                    const SizedBox(width: 9),
                    Expanded(child: Text(category, style: TextStyle(color: accent, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.1))),
                    Icon(Icons.arrow_outward_rounded, color: accent, size: 17),
                  ],
                ),
                const SizedBox(height: 13),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: const TextStyle(color: Color(0xFFF0E8D8), fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -0.35)),
                          const SizedBox(height: 6),
                          Text(subtitle, style: const TextStyle(color: Color(0xFFB8B0A2), fontSize: 11, height: 1.45)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 49,
                      height: 49,
                      decoration: BoxDecoration(color: accent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(13), border: Border.all(color: accent.withValues(alpha: 0.42))),
                      child: Icon(icon, color: accent, size: 26),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Divider(color: accent.withValues(alpha: 0.2), height: 1),
                const SizedBox(height: 10),
                Text(meta, style: TextStyle(color: accent.withValues(alpha: 0.9), fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
              ],
            ),
          ),
        ),
      );
}

class _CampaignShell extends StatelessWidget {
  const _CampaignShell({
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.child,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Color accent;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF171513),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 7, 17, 12),
                child: Row(
                  children: [
                    IconButton.filledTonal(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                      style: IconButton.styleFrom(foregroundColor: const Color(0xFFE9E0D1), backgroundColor: Colors.white.withValues(alpha: 0.07)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(subtitle, style: TextStyle(color: accent, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.3)),
                          Text(title, style: const TextStyle(color: Color(0xFFF0E8D8), fontSize: 18, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                    ?trailing, 
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 5, 16, 28),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      );
}

class _CampaignPanel extends StatelessWidget {
  const _CampaignPanel({required this.child, this.accent});
  final Widget child;
  final Color? accent;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: const Color(0xFF24201C),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: (accent ?? const Color(0xFF554B3E)).withValues(alpha: 0.7)),
        ),
        child: child,
      );
}

class _CampaignHeading extends StatelessWidget {
  const _CampaignHeading(this.text, {this.trailing});
  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Row(
          children: [
            Expanded(child: Text(text.toUpperCase(), style: const TextStyle(color: Color(0xFFC8B99F), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2))),
            if (trailing != null) Text(trailing!, style: const TextStyle(color: Color(0xFF918674), fontSize: 9, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

class _CampaignMeter extends StatelessWidget {
  const _CampaignMeter({required this.label, required this.value, required this.max, required this.accent, this.suffix = ''});
  final String label;
  final int value;
  final int max;
  final Color accent;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    final ratio = (value / max).clamp(0.0, 1.0).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label.toUpperCase(), style: const TextStyle(color: Color(0xFFB6AC9C), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 0.8))),
            Text(value.toString() + suffix, style: TextStyle(color: accent, fontSize: 11, fontWeight: FontWeight.w900)),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(value: ratio, minHeight: 6, color: accent, backgroundColor: const Color(0xFF454038)),
        ),
      ],
    );
  }
}

class _QuietAction extends StatelessWidget {
  const _QuietAction({
    required this.title,
    required this.description,
    required this.accent,
    required this.onTap,
    this.enabled = true,
    this.leading = Icons.arrow_forward_rounded,
  });

  final String title;
  final String description;
  final Color accent;
  final VoidCallback onTap;
  final bool enabled;
  final IconData leading;

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: enabled ? 1 : 0.42,
        child: Material(
          color: const Color(0xFF2A2520),
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(13),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
              child: Row(
                children: [
                  Icon(leading, color: accent, size: 19),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: const TextStyle(color: Color(0xFFE7DECF), fontSize: 11, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 3),
                        Text(description, style: const TextStyle(color: Color(0xFFA69B8B), fontSize: 9.5, height: 1.35)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right_rounded, color: accent.withValues(alpha: 0.8), size: 18),
                ],
              ),
            ),
          ),
        ),
      );
}

// DOSSIÊ VÉSPERA

class _DossierGameScreen extends StatefulWidget {
  const _DossierGameScreen();

  @override
  State<_DossierGameScreen> createState() => _DossierGameScreenState();
}

class _DossierGameScreenState extends State<_DossierGameScreen> {
  final _case = DossierCaseEngine();
  String _suspect = 'helena';
  String _motive = 'fraude';
  String _method = 'painel';
  String? _selectedEvidence;
  String? _evidenceA;
  String? _evidenceB;
  String? _connectionFeedback;
  static const _accent = Color(0xFFC69A64);

  void _inspect(String scene) {
    final found = _case.inspectScene(scene);
    setState(() {
      if (found.isNotEmpty) _selectedEvidence = found.first.id;
      final allEvidence = _case.evidence;
      _evidenceA ??= allEvidence.isNotEmpty ? allEvidence.first.id : null;
      _evidenceB ??= allEvidence.length > 1 ? allEvidence[1].id : null;
    });
    final message = found.isEmpty
        ? 'O local já foi examinado. Não há novos vestígios visíveis.'
        : '${found.length} nova(s) evidência(s) adicionada(s) ao dossiê.';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }


  void _connectEvidence(String firstId, String secondId) {
    final connected = _case.connectEvidence(firstId, secondId);
    setState(() {
      _connectionFeedback = connected
          ? 'Ligação confirmada. As duas provas sustentam a mesma linha de investigação.'
          : 'Essa relação não é sustentada pelos dados disponíveis. Revise os registros.';
    });
  }

  void _interrogate(String suspect) {
    final interview = _case.interrogate(suspect);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF29231D),
        title: Text(interview.title, style: const TextStyle(color: Color(0xFFF0E8D8), fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(DossierCaseEngine.suspectNames[suspect] ?? suspect, style: const TextStyle(color: _accent, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)),
            const SizedBox(height: 10),
            Text(interview.statement, style: const TextStyle(color: Color(0xFFE8DECE), fontSize: 13, height: 1.5)),
            const SizedBox(height: 15),
            const Text('CONFRONTO', style: TextStyle(color: _accent, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
            const SizedBox(height: 5),
            Text(interview.contradiction, style: const TextStyle(color: Color(0xFFBEB19D), fontSize: 11, height: 1.45)),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Registrar depoimento'))],
      ),
    );
    setState(() {});
  }

  void _accuse() {
    if (!_case.canAccuse) return;
    final result = _case.accuse(suspectId: _suspect, motiveId: _motive, methodId: _method);
    setState(() {});
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF29231D),
        title: Text(result.correct ? 'Caso solucionado' : 'Conclusão inconclusiva', style: const TextStyle(color: Color(0xFFF0E8D8), fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ÍNDICE DE INVESTIGAÇÃO  ${result.score}/100', style: const TextStyle(color: _accent, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
            const SizedBox(height: 10),
            Text(result.summary, style: const TextStyle(color: Color(0xFFE5DCCB), fontSize: 12, height: 1.5)),
            if (result.missedEvidence.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('PONTOS NÃO RESOLVIDOS', style: TextStyle(color: _accent, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1)),
              const SizedBox(height: 5),
              for (final item in result.missedEvidence)
                Text('• $item', style: const TextStyle(color: Color(0xFFBEB19D), fontSize: 10)),
            ],
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Fechar relatório'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final evidence = _case.evidence;
    final evidenceOptions = <String, String>{
      for (final item in evidence) item.id: item.title,
    };
    final evidenceIds = evidenceOptions.keys.toList();
    final String? linkA = evidenceIds.isEmpty
        ? null
        : (evidenceIds.contains(_evidenceA) ? _evidenceA! : evidenceIds.first);
    final String? linkB = evidenceIds.length > 1
        ? (evidenceIds.contains(_evidenceB) && _evidenceB != linkA
            ? _evidenceB
            : evidenceIds.firstWhere((id) => id != linkA))
        : null;
    final VoidCallback? connectEvidence = linkA != null && linkB != null && linkA != linkB
        ? () => _connectEvidence(linkA, linkB)
        : null;
    return _CampaignShell(
      title: 'Dossiê Véspera',
      subtitle: 'INVESTIGAÇÃO  /  CASO 01',
      accent: _accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CampaignPanel(
            accent: _accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ESTAÇÃO VÉSPERA · 23H41', style: TextStyle(color: _accent, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.3)),
                const SizedBox(height: 8),
                const Text('A morte no arquivo', style: TextStyle(color: Color(0xFFF0E8D8), fontSize: 24, fontWeight: FontWeight.w800, height: 1.08)),
                const SizedBox(height: 8),
                const Text('O diretor científico foi encontrado morto numa sala trancada. A tempestade isolou a estação, e quatro pessoas permanecem no prédio. A polícia só chegará pela manhã.', style: TextStyle(color: Color(0xFFB8AFA0), fontSize: 11, height: 1.5)),
                const SizedBox(height: 13),
                Row(
                  children: [
                    Expanded(child: _CaseCounter(value: '${evidence.length}/10', label: 'EVIDÊNCIAS')),
                    const SizedBox(width: 5),
                    Expanded(child: _CaseCounter(value: '${_case.interviewed.length}/4', label: 'DEPOIMENTOS')),
                    const SizedBox(width: 5),
                    Expanded(child: _CaseCounter(value: '${_case.connectionCount}/5', label: 'LIGAÇÕES')),
                    const SizedBox(width: 5),
                    Expanded(child: _CaseCounter(value: _case.canAccuse ? 'LIBERADA' : 'BLOQUEADA', label: 'ACUSAÇÃO')),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const _CampaignHeading('Locais para examinar', trailing: '4 SETORES'),
          for (final scene in DossierCaseEngine.sceneOrder) ...[
            _QuietAction(
              title: DossierCaseEngine.sceneTitles[scene]!,
              description: _sceneDescription(scene),
              accent: _accent,
              leading: _sceneIcon(scene),
              enabled: !_case.completed,
              onTap: () => _inspect(scene),
            ),
            const SizedBox(height: 7),
          ],
          const SizedBox(height: 12),
          _CampaignHeading('Quadro de evidências', trailing: '${evidence.length} REGISTRADAS'),
          if (evidence.isEmpty)
            const _CampaignPanel(child: Text('Ainda não há provas no dossiê. Examine os setores da estação e registre cada vestígio.', style: TextStyle(color: Color(0xFFADA291), fontSize: 11, height: 1.45)))
          else
            for (final item in evidence)
              _EvidenceTile(
                evidence: item,
                selected: _selectedEvidence == item.id,
                onTap: () => setState(() => _selectedEvidence = item.id),
              ),

          const SizedBox(height: 15),
          _CampaignHeading('Relações entre evidências', trailing: '${_case.connectionCount}/5 CONFIRMADAS'),
          _CampaignPanel(
            accent: _accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Uma prova isolada pode enganar. Cruze dois registros e registre apenas as relações que forem sustentadas pelos fatos.',
                  style: TextStyle(color: Color(0xFFB8AFA0), fontSize: 10.5, height: 1.45),
                ),
                if (evidence.length < 2) ...[
                  const SizedBox(height: 10),
                  const Text('Examine pelo menos dois locais para começar a estabelecer ligações.', style: TextStyle(color: Color(0xFFC69A64), fontSize: 9, fontWeight: FontWeight.w700)),
                ] else ...[
                  const SizedBox(height: 12),
                  _CaseDropdown(
                    label: 'PRIMEIRA EVIDÊNCIA',
                    value: linkA!,
                    enabled: !_case.completed,
                    items: evidenceOptions,
                    onChanged: (value) => setState(() => _evidenceA = value),
                  ),
                  const SizedBox(height: 9),
                  _CaseDropdown(
                    label: 'SEGUNDA EVIDÊNCIA',
                    value: linkB!,
                    enabled: !_case.completed,
                    items: evidenceOptions,
                    onChanged: (value) => setState(() => _evidenceB = value),
                  ),
                  const SizedBox(height: 10),
                  if (_connectionFeedback != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 9),
                      child: Text(
                        _connectionFeedback!,
                        style: TextStyle(
                          color: _connectionFeedback!.startsWith('Ligação confirmada')
                              ? const Color(0xFF9DB5A0)
                              : const Color(0xFFD17B6D),
                          fontSize: 9.5,
                          height: 1.4,
                        ),
                      ),
                    ),
                  SizedBox(
                    height: 45,
                    child: OutlinedButton.icon(
                      onPressed: !_case.completed ? connectEvidence : null,
                      icon: const Icon(Icons.account_tree_outlined, size: 17),
                      label: const Text('CONFRONTAR E REGISTRAR'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _accent,
                        disabledForegroundColor: const Color(0xFF7C7264),
                        side: const BorderSide(color: Color(0xFF8F6E49)),
                        textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 0.6),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 18),
          const _CampaignHeading('Interrogatórios', trailing: '4 ENVOLVIDOS'),
          for (final suspect in DossierCaseEngine.suspectNames.keys) ...[
            _SuspectTile(
              name: DossierCaseEngine.suspectNames[suspect]!,
              role: DossierCaseEngine.suspectRoles[suspect]!,
              interviewed: _case.interviewed.contains('$suspect:versao'),
              onTap: _case.completed ? null : () => _interrogate(suspect),
            ),
            const SizedBox(height: 7),
          ],
          const SizedBox(height: 18),
          _CampaignPanel(
            accent: _accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('RELATÓRIO DE CONCLUSÃO', style: TextStyle(color: _accent, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                const SizedBox(height: 6),
                const Text('Cruze os registros e identifique responsável, motivo e método. A acusação exige quatro provas, dois depoimentos e duas relações confirmadas entre evidências.', style: TextStyle(color: Color(0xFFB8AFA0), fontSize: 10.5, height: 1.45)),
                const SizedBox(height: 13),
                _CaseDropdown(
                  label: 'RESPONSÁVEL',
                  value: _suspect,
                  enabled: !_case.completed,
                  items: DossierCaseEngine.suspectNames,
                  onChanged: (value) => setState(() => _suspect = value),
                ),
                const SizedBox(height: 10),
                _CaseDropdown(
                  label: 'MOTIVO',
                  value: _motive,
                  enabled: !_case.completed,
                  items: const {'fraude': 'Encobrir fraude contábil', 'vinganca': 'Vingança profissional', 'chantagem': 'Impedir chantagem', 'furto': 'Roubar dados científicos'},
                  onChanged: (value) => setState(() => _motive = value),
                ),
                const SizedBox(height: 10),
                _CaseDropdown(
                  label: 'MÉTODO',
                  value: _method,
                  enabled: !_case.completed,
                  items: const {'painel': 'Chave e painel interno', 'veneno': 'Substância antes da reunião', 'invasao': 'Passagem externa no apagão', 'remoto': 'Comando remoto da portaria'},
                  onChanged: (value) => setState(() => _method = value),
                ),
                const SizedBox(height: 13),
                SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: _case.canAccuse && !_case.completed ? _accuse : null,
                    icon: const Icon(Icons.gavel_rounded, size: 17),
                    label: Text(_case.completed ? 'CASO ENCERRADO' : 'APRESENTAR ACUSAÇÃO'),
                    style: FilledButton.styleFrom(backgroundColor: _accent, disabledBackgroundColor: const Color(0xFF51483A), foregroundColor: const Color(0xFF201A14), textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.7)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _sceneDescription(String scene) => switch (scene) {
        'portaria' => 'Registros eletrônicos e gravações do corredor.',
        'arquivo' => 'A sala onde a vítima foi encontrada.',
        'seguranca' => 'Logs de fechadura e ordens de serviço.',
        'oficina' => 'Ferramentas e componentes do sistema de acesso.',
        _ => '',
      };

  static IconData _sceneIcon(String scene) => switch (scene) {
        'portaria' => Icons.door_front_door_outlined,
        'arquivo' => Icons.folder_open_rounded,
        'seguranca' => Icons.lock_outline_rounded,
        'oficina' => Icons.settings_suggest_rounded,
        _ => Icons.search_rounded,
      };
}

class _CaseCounter extends StatelessWidget {
  const _CaseCounter({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 5),
        decoration: BoxDecoration(color: const Color(0xFF171513), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFF5A4B38))),
        child: Column(
          children: [
            FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: const TextStyle(color: _DossierGameScreenState._accent, fontSize: 13, fontWeight: FontWeight.w900))),
            const SizedBox(height: 3),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF928776), fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: 0.7)),
          ],
        ),
      );
}

class _EvidenceTile extends StatelessWidget {
  const _EvidenceTile({required this.evidence, required this.selected, required this.onTap});
  final CaseEvidence evidence;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 7),
        decoration: BoxDecoration(color: selected ? const Color(0xFF3A2F23) : const Color(0xFF24201C), borderRadius: BorderRadius.circular(12), border: Border.all(color: selected ? const Color(0xFFC69A64) : const Color(0xFF514638))),
        child: ExpansionTile(
          initiallyExpanded: selected,
          onExpansionChanged: (_) => onTap(),
          iconColor: const Color(0xFFC69A64),
          collapsedIconColor: const Color(0xFF9F917B),
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          childrenPadding: const EdgeInsets.fromLTRB(13, 0, 13, 13),
          title: Text(evidence.title, style: const TextStyle(color: Color(0xFFE5DCCB), fontSize: 11, fontWeight: FontWeight.w800)),
          subtitle: Text(evidence.location.toUpperCase(), style: const TextStyle(color: Color(0xFFC69A64), fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: 1)),
          children: [
            Text(evidence.description, style: const TextStyle(color: Color(0xFFC0B5A4), fontSize: 10.5, height: 1.45)),
            const SizedBox(height: 9),
            Text('RELEVÂNCIA: ${evidence.relevance}', style: const TextStyle(color: Color(0xFFE0C295), fontSize: 9.5, height: 1.4, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

class _SuspectTile extends StatelessWidget {
  const _SuspectTile({required this.name, required this.role, required this.interviewed, required this.onTap});
  final String name;
  final String role;
  final bool interviewed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(color: const Color(0xFF24201C), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF514638))),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: const Color(0xFFC69A64).withValues(alpha: 0.12), shape: BoxShape.circle, border: Border.all(color: const Color(0xFFC69A64).withValues(alpha: 0.4))),
              child: const Icon(Icons.person_outline_rounded, color: Color(0xFFC69A64), size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: const TextStyle(color: Color(0xFFE5DCCB), fontSize: 11, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(role, style: const TextStyle(color: Color(0xFF9D9282), fontSize: 9)),
            ])),
            TextButton(onPressed: onTap, child: Text(interviewed ? 'REVER' : 'INTERROGAR', style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 0.5))),
          ],
        ),
      );
}

class _CaseDropdown extends StatelessWidget {
  const _CaseDropdown({required this.label, required this.value, required this.items, required this.enabled, required this.onChanged});
  final String label;
  final String value;
  final Map<String, String> items;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFFB8A98F), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1)),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(color: const Color(0xFF171513), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFF5A4B38))),
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              dropdownColor: const Color(0xFF29231D),
              iconEnabledColor: const Color(0xFFC69A64),
              iconDisabledColor: const Color(0xFF746B5E),
              style: const TextStyle(color: Color(0xFFE5DCCB), fontSize: 10),
              onChanged: enabled ? (next) { if (next != null) onChanged(next); } : null,
              items: [
                for (final entry in items.entries)
                  DropdownMenuItem<String>(value: entry.key, child: Text(entry.value, maxLines: 2, overflow: TextOverflow.ellipsis)),
              ],
            ),
          ),
        ],
      );
}

// LINHA DE RUPTURA

class _ExpeditionGameScreen extends StatefulWidget {
  const _ExpeditionGameScreen();

  @override
  State<_ExpeditionGameScreen> createState() => _ExpeditionGameScreenState();
}

class _ExpeditionGameScreenState extends State<_ExpeditionGameScreen> {
  final _game = ExpeditionGameEngine();
  static const _accent = Color(0xFF8FA69B);

  void _perform(String action) {
    try {
      setState(() => _game.perform(action));
    } on StateError catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  void _resolveEvent(String choice) {
    setState(() => _game.chooseEvent(choice));
  }

  void _restart() {
    setState(() {
      _game
        ..day = 1
        ..actionsLeft = 3
        ..water = 7
        ..food = 5
        ..health = 100
        ..energy = 82
        ..morale = 64
        ..scrap = 0
        ..signal = 0
        ..salvageCount = 0
        ..batteryFound = false
        ..pendingEvent = null
        ..status = CampaignStatus.active;
      _game.log
        ..clear()
        ..addAll([
            'A tempestade destruiu o transporte. O rádio de emergência está incompleto.',
            'O abrigo improvisado protege contra o vento, mas os suprimentos não durarão.',
          ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    return _CampaignShell(
      title: 'Linha de Ruptura',
      subtitle: 'SOBREVIVÊNCIA  /  EXPEDIÇÃO',
      accent: _accent,
      trailing: Text('DIA ${game.day}/10', style: const TextStyle(color: Color(0xFFD5C8B3), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CampaignPanel(
            accent: _accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('RELATÓRIO DE CAMPO · SETOR 04', style: TextStyle(color: _accent, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                const SizedBox(height: 7),
                const Text('A transmissão precisa voltar.', style: TextStyle(color: Color(0xFFF0E8D8), fontSize: 21, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const Text('Você tem dez dias para reparar o transmissor, encontrar uma bateria e sustentar a expedição até que o sinal alcance a rede de resgate.', style: TextStyle(color: Color(0xFFB8B0A2), fontSize: 10.5, height: 1.45)),
                const SizedBox(height: 14),
                _CampaignMeter(label: 'Sinal do transmissor', value: game.signal, max: 100, accent: _accent, suffix: '%'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _FieldStat(label: 'PEÇAS', value: game.scrap.toString(), icon: Icons.handyman_outlined)),
                    const SizedBox(width: 7),
                    Expanded(child: _FieldStat(label: 'BATERIA', value: game.batteryFound ? 'LOCALIZADA' : 'AUSENTE', icon: Icons.battery_5_bar_rounded)),
                    const SizedBox(width: 7),
                    Expanded(child: _FieldStat(label: 'AÇÕES', value: '${game.actionsLeft}/3', icon: Icons.schedule_rounded)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          const _CampaignHeading('Condição da expedição'),
          _CampaignPanel(
            child: Column(
              children: [
                _CampaignMeter(label: 'Saúde', value: game.health, max: 100, accent: const Color(0xFFD17B6D)),
                const SizedBox(height: 12),
                _CampaignMeter(label: 'Energia', value: game.energy, max: 100, accent: const Color(0xFFE0BD78)),
                const SizedBox(height: 12),
                _CampaignMeter(label: 'Moral', value: game.morale, max: 100, accent: const Color(0xFF9DB5A0)),
                const SizedBox(height: 12),
                _CampaignMeter(label: 'Água', value: game.water, max: 20, accent: const Color(0xFF83AFC0)),
                const SizedBox(height: 12),
                _CampaignMeter(label: 'Alimento', value: game.food, max: 18, accent: const Color(0xFFD2AA77)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (game.pendingEvent != null) ...[
            _CampaignPanel(
              accent: const Color(0xFFD1A76D),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('EVENTO DE CAMPO · DECISÃO NECESSÁRIA', style: TextStyle(color: Color(0xFFD1A76D), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1)),
                  const SizedBox(height: 8),
                  Text(game.pendingEvent!.title, style: const TextStyle(color: Color(0xFFF0E8D8), fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(game.pendingEvent!.description, style: const TextStyle(color: Color(0xFFB8B0A2), fontSize: 10.5, height: 1.45)),
                  const SizedBox(height: 12),
                  for (final choice in game.pendingEvent!.choices) ...[
                    _QuietAction(title: choice.label, description: choice.description, accent: const Color(0xFFD1A76D), leading: Icons.arrow_right_alt_rounded, onTap: () => _resolveEvent(choice.id)),
                    const SizedBox(height: 7),
                  ],
                ],
              ),
            ),
          ] else if (game.isActive) ...[
            const _CampaignHeading('Ações disponíveis', trailing: 'ESCOLHA COM CUIDADO'),
            _QuietAction(title: 'Coletar água', description: 'Reabastece o reservatório em 5 unidades. Custo: 5 energia.', accent: const Color(0xFF83AFC0), leading: Icons.water_drop_outlined, enabled: game.canAct && game.energy >= 5, onTap: () => _perform('water')),
            const SizedBox(height: 7),
            _QuietAction(title: 'Procurar alimento', description: 'Obtém 3 rações. Custo: 8 energia.', accent: const Color(0xFFD2AA77), leading: Icons.restaurant_outlined, enabled: game.canAct && game.energy >= 8, onTap: () => _perform('food')),
            const SizedBox(height: 7),
            _QuietAction(title: 'Vasculhar destroços', description: 'Recupera componentes. A bateria surge após a segunda busca.', accent: const Color(0xFFC7B9A0), leading: Icons.inventory_2_outlined, enabled: game.canAct && game.energy >= 10, onTap: () => _perform('salvage')),
            const SizedBox(height: 7),
            _QuietAction(title: 'Reparar transmissor', description: 'Consome 3 peças e recupera 25% do sinal. Exige bateria.', accent: const Color(0xFF9DB5A0), leading: Icons.settings_input_antenna_rounded, enabled: game.canAct && game.batteryFound && game.scrap >= 3 && game.energy >= 8, onTap: () => _perform('repair')),
            const SizedBox(height: 7),
            _QuietAction(title: 'Descansar no abrigo', description: 'Recupera 24 energia, 3 saúde e 3 moral.', accent: const Color(0xFFB8A9A0), leading: Icons.bedtime_outlined, enabled: game.canAct, onTap: () => _perform('rest')),
            const SizedBox(height: 7),
            _QuietAction(title: 'Reconhecer a encosta', description: 'Recupera moral e amplia o reconhecimento do terreno. Custo: 7 energia.', accent: const Color(0xFF9DB5A0), leading: Icons.terrain_rounded, enabled: game.canAct && game.energy >= 7, onTap: () => _perform('scout')),
          ],
          if (!game.isActive) ...[
            _CampaignPanel(
              accent: game.status == CampaignStatus.won ? const Color(0xFF9DB5A0) : const Color(0xFFD17B6D),
              child: Column(
                children: [
                  Icon(game.status == CampaignStatus.won ? Icons.cell_tower_rounded : Icons.report_gmailerrorred_rounded, color: game.status == CampaignStatus.won ? const Color(0xFF9DB5A0) : const Color(0xFFD17B6D), size: 38),
                  const SizedBox(height: 8),
                  Text(game.statusLabel, style: const TextStyle(color: Color(0xFFF0E8D8), fontSize: 19, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(game.status == CampaignStatus.won ? 'A equipe de resgate confirmou sua posição. A expedição foi concluída.' : 'Os recursos ou o prazo chegaram ao limite antes que o sinal pudesse ser concluído.', textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFB8B0A2), fontSize: 10.5, height: 1.45)),
                  const SizedBox(height: 13),
                  _CampaignButton(label: 'Iniciar nova expedição', accent: _accent, onTap: _restart),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          const _CampaignHeading('Diário de campo'),
          _CampaignPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final entry in game.log)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(padding: EdgeInsets.only(top: 4), child: Icon(Icons.remove_rounded, color: _accent, size: 12)),
                        const SizedBox(width: 7),
                        Expanded(child: Text(entry, style: const TextStyle(color: Color(0xFFB8B0A2), fontSize: 9.5, height: 1.4))),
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

class _FieldStat extends StatelessWidget {
  const _FieldStat({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        decoration: BoxDecoration(color: const Color(0xFF191714), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFF514B40))),
        child: Column(
          children: [
            Icon(icon, color: const Color(0xFFB7AC9A), size: 15),
            const SizedBox(height: 4),
            FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: const TextStyle(color: Color(0xFFE8DECE), fontSize: 10, fontWeight: FontWeight.w900))),
            const SizedBox(height: 3),
            Text(label, style: const TextStyle(color: Color(0xFF9B9284), fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: 0.7)),
          ],
        ),
      );
}

// CONSELHO DE FERRO

class _CouncilGameScreen extends StatefulWidget {
  const _CouncilGameScreen();

  @override
  State<_CouncilGameScreen> createState() => _CouncilGameScreenState();
}

class _CouncilGameScreenState extends State<_CouncilGameScreen> {
  final _game = CouncilGameEngine();
  static const _accent = Color(0xFFB78E78);

  void _choose(String id) {
    setState(() => _game.choose(id));
  }

  void _restart() {
    setState(() {
      _game
        ..year = 1
        ..gold = 55
        ..grain = 65
        ..authority = 55
        ..army = 45
        ..unrest = 25
        ..status = CampaignStatus.active
        ..lastChoice = null;
      _game.chronicle
        ..clear()
        ..addAll([
            'O conselho assume o reino após uma sucessão contestada.',
            'As reservas estão estáveis, mas a autoridade ainda precisa ser consolidada.',
          ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    return _CampaignShell(
      title: 'Conselho de Ferro',
      subtitle: 'ESTRATÉGIA  /  ADMINISTRAÇÃO',
      accent: _accent,
      trailing: Text('ANO ${game.year}/8', style: const TextStyle(color: Color(0xFFD5C8B3), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CampaignPanel(
            accent: _accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('COROA · CONSELHO CENTRAL', style: TextStyle(color: _accent, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1)),
                const SizedBox(height: 7),
                const Text('Um reino não se governa apenas pela força.', style: TextStyle(color: Color(0xFFF0E8D8), fontSize: 20, fontWeight: FontWeight.w800, height: 1.15)),
                const SizedBox(height: 7),
                const Text('Durante oito anos, responda a crises sucessivas equilibrando tesouro, abastecimento, legitimidade, força militar e ordem pública.', style: TextStyle(color: Color(0xFFB8B0A2), fontSize: 10.5, height: 1.45)),
                const SizedBox(height: 13),
                Row(
                  children: [
                    Expanded(child: _FieldStat(label: 'ESTABILIDADE', value: '${game.stability}/100', icon: Icons.balance_rounded)),
                    const SizedBox(width: 8),
                    Expanded(child: _FieldStat(label: 'TESOURO', value: game.gold.toString(), icon: Icons.account_balance_wallet_outlined)),
                    const SizedBox(width: 8),
                    Expanded(child: _FieldStat(label: 'ORDEM', value: (100 - game.unrest).toString(), icon: Icons.gavel_rounded)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          const _CampaignHeading('Indicadores do reino'),
          _CampaignPanel(
            child: Column(
              children: [
                _CampaignMeter(label: 'Tesouro', value: (game.gold + 25).clamp(0, 150).toInt(), max: 150, accent: const Color(0xFFD0B16E), suffix: ' / 125+'),
                const SizedBox(height: 12),
                _CampaignMeter(label: 'Abastecimento', value: game.grain, max: 100, accent: const Color(0xFFB99A73)),
                const SizedBox(height: 12),
                _CampaignMeter(label: 'Autoridade', value: game.authority, max: 100, accent: const Color(0xFFB78E78)),
                const SizedBox(height: 12),
                _CampaignMeter(label: 'Força militar', value: game.army, max: 100, accent: const Color(0xFF8EA0A2)),
                const SizedBox(height: 12),
                _CampaignMeter(label: 'Instabilidade social', value: game.unrest, max: 100, accent: const Color(0xFFD17B6D)),
              ],
            ),
          ),
          const SizedBox(height: 17),
          if (game.isActive) ...[
            _CampaignPanel(
              accent: _accent,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('CRISE ${game.year.toString().padLeft(2, '0')}  /  DECISÃO DO CONSELHO', style: const TextStyle(color: _accent, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                  const SizedBox(height: 8),
                  Text(game.crisis.title, style: const TextStyle(color: Color(0xFFF0E8D8), fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(game.crisis.briefing, style: const TextStyle(color: Color(0xFFB8B0A2), fontSize: 10.5, height: 1.45)),
                ],
              ),
            ),
            const SizedBox(height: 13),
            const _CampaignHeading('Decretos possíveis', trailing: 'ESCOLHA UM'),
            for (final choice in game.crisis.choices) ...[
              _DecreeCard(choice: choice, onTap: () => _confirmDecision(choice)),
              const SizedBox(height: 8),
            ],
          ] else ...[
            _CampaignPanel(
              accent: game.status == CampaignStatus.won ? const Color(0xFF9DB5A0) : const Color(0xFFD17B6D),
              child: Column(
                children: [
                  Icon(game.status == CampaignStatus.won ? Icons.account_balance_rounded : Icons.warning_amber_rounded, color: game.status == CampaignStatus.won ? const Color(0xFF9DB5A0) : const Color(0xFFD17B6D), size: 40),
                  const SizedBox(height: 8),
                  Text(game.statusLabel, style: const TextStyle(color: Color(0xFFF0E8D8), fontSize: 19, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(game.status == CampaignStatus.won ? 'O governo atravessou oito anos de crises com instituições e reservas suficientes para manter a sucessão.' : 'O equilíbrio entre economia, abastecimento, autoridade e força foi perdido.', textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFB8B0A2), fontSize: 10.5, height: 1.45)),
                  const SizedBox(height: 13),
                  _CampaignButton(label: 'Nova campanha', accent: _accent, onTap: _restart),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          const _CampaignHeading('Crônica do conselho'),
          _CampaignPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final item in game.chronicle)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(padding: EdgeInsets.only(top: 4), child: Icon(Icons.circle, color: _accent, size: 6)),
                        const SizedBox(width: 8),
                        Expanded(child: Text(item, style: const TextStyle(color: Color(0xFFB8B0A2), fontSize: 9.5, height: 1.4))),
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

  Future<void> _confirmDecision(CouncilChoice choice) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF29231D),
        title: Text(choice.title, style: const TextStyle(color: Color(0xFFF0E8D8), fontWeight: FontWeight.w800)),
        content: Text('${choice.description}\n\nOs efeitos desta decisão são permanentes nesta campanha.', style: const TextStyle(color: Color(0xFFB8B0A2), fontSize: 12, height: 1.5)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Voltar')),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: _accent, foregroundColor: const Color(0xFF201A14)),
            child: const Text('Confirmar decreto'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) _choose(choice.id);
  }
}

class _DecreeCard extends StatelessWidget {
  const _DecreeCard({required this.choice, required this.onTap});
  final CouncilChoice choice;
  final VoidCallback onTap;

  static const _labels = {'gold': 'Tesouro', 'grain': 'Abastecimento', 'authority': 'Autoridade', 'army': 'Exército', 'unrest': 'Instabilidade'};

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFF24201C),
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(13), border: Border.all(color: const Color(0xFF5C493D))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(choice.title, style: const TextStyle(color: Color(0xFFE9E0D1), fontSize: 12, fontWeight: FontWeight.w800))),
                    const Icon(Icons.arrow_forward_ios_rounded, color: _CouncilGameScreenState._accent, size: 13),
                  ],
                ),
                const SizedBox(height: 5),
                Text(choice.description, style: const TextStyle(color: Color(0xFFB8B0A2), fontSize: 10, height: 1.4)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 5,
                  children: [
                    for (final effect in choice.effects.entries)
                      _EffectTag(
                        label: '${_labels[effect.key] ?? effect.key} ${effect.value > 0 ? '+' : ''}${effect.value}',
                        positive: effect.key == 'unrest' ? effect.value < 0 : effect.value > 0,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}

class _EffectTag extends StatelessWidget {
  const _EffectTag({required this.label, required this.positive});
  final String label;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    final color = positive ? const Color(0xFF9DB5A0) : const Color(0xFFD17B6D);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6), border: Border.all(color: color.withValues(alpha: 0.3))),
      child: Text(label, style: TextStyle(color: color, fontSize: 8, fontWeight: FontWeight.w800)),
    );
  }
}

class _CampaignButton extends StatelessWidget {
  const _CampaignButton({required this.label, required this.accent, required this.onTap});
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 47,
        child: FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: const Color(0xFF201A14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
          child: Text(label.toUpperCase(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
        ),
      );
}
