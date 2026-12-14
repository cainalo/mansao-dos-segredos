/// Aviso automático de versão nova e atalho para baixar o APK.
library;

import 'package:material_ui/material_ui.dart';

import '../services/update_service.dart';
import 'brand.dart';

class UpdateNotice extends StatefulWidget {
  const UpdateNotice({super.key});

  @override
  State<UpdateNotice> createState() => _UpdateNoticeState();
}

class _UpdateNoticeState extends State<UpdateNotice> {
  TurmoraUpdate? _update;
  bool _checking = true;
  bool _opening = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    if (mounted) {
      setState(() {
        _checking = true;
        _error = null;
      });
    }
    try {
      final update = await TurmoraUpdate.check();
      if (!mounted) return;
      setState(() {
        _update = update?.available == true ? update : null;
        _checking = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _error = 'Não foi possível verificar agora.';
      });
    }
  }

  Future<void> _download() async {
    final update = _update;
    if (update == null || _opening) return;
    setState(() => _opening = true);
    try {
      final opened = await update.download();
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível abrir o download.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Falha ao abrir o download do APK.')),
        );
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final update = _update;
    if (update == null && !_checking && _error == null) {
      return Align(
        alignment: Alignment.centerRight,
        child: TextButton.icon(
          onPressed: _check,
          icon: const Icon(Icons.system_update_alt, size: 16),
          label: const Text('Verificar atualizações'),
          style: TextButton.styleFrom(
            foregroundColor: TurmoraColors.muted,
            textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ),
      );
    }

    if (update == null && !_checking && _error != null) {
      return Align(
        alignment: Alignment.centerRight,
        child: TextButton.icon(
          onPressed: _check,
          icon: const Icon(Icons.refresh, size: 16),
          label: const Text('Tentar verificar novamente'),
          style: TextButton.styleFrom(
            foregroundColor: TurmoraColors.muted,
            textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ),
      );
    }

    if (update == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 10),
        child: LinearProgressIndicator(
          minHeight: 2,
          backgroundColor: Colors.transparent,
          color: TurmoraColors.blue,
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: 17),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF243B57),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: TurmoraColors.mint.withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.system_update_alt, color: TurmoraColors.mint, size: 21),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'Atualização disponível',
                  style: TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                'v\${update.latestVersion}',
                style: const TextStyle(
                  color: TurmoraColors.mint,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            update.releaseName,
            style: const TextStyle(
              color: TurmoraColors.muted,
              fontSize: 11,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 46,
            child: FilledButton.icon(
              onPressed: _opening ? null : _download,
              icon: Icon(_opening ? Icons.hourglass_top : Icons.download_rounded),
              label: Text(_opening ? 'Abrindo download…' : 'Baixar atualização'),
              style: FilledButton.styleFrom(
                backgroundColor: TurmoraColors.mint,
                foregroundColor: TurmoraColors.ink,
                textStyle: const TextStyle(fontWeight: FontWeight.w900),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Após baixar, abra o APK e confirme a instalação no Android.',
            textAlign: TextAlign.center,
            style: TextStyle(color: TurmoraColors.muted, fontSize: 10),
          ),
        ],
      ),
    );
  }
}
