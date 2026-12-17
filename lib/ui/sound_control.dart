/// Botão flutuante de som e folha de ajustes (volume, mudo e música).
library;

import 'package:material_ui/material_ui.dart';

import '../services/sound_service.dart';
import 'brand.dart';
import 'motion.dart';

/// Botão redondo translúcido que abre os ajustes de som.
///
/// O ícone reflete o estado ao vivo: mudo, música desligada ou som ligado.
/// Pode ser colocado no topo de qualquer tela (catálogo e jogos).
class BotaoDeSom extends StatelessWidget {
  const BotaoDeSom({super.key, this.tamanho = 40});

  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final som = ServicoDeSom.instancia;
    return AnimatedBuilder(
      animation: Listenable.merge([som.mudo, som.musicaAtiva, som.volume]),
      builder: (context, _) {
        final silenciado = som.mudo.value || som.volume.value <= 0;
        return Tooltip(
          message: 'Som',
          child: TurmoraPressable(
            scale: 0.92,
            child: GestureDetector(
              onTap: () => mostrarFolhaDeSom(context),
              child: Container(
                width: tamanho,
                height: tamanho,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.07),
                  shape: BoxShape.circle,
                  border: Border.all(color: TurmoraColors.border),
                ),
                child: Icon(
                  silenciado
                      ? Icons.volume_off_rounded
                      : som.musicaAtiva.value
                      ? Icons.volume_up_rounded
                      : Icons.music_off_rounded,
                  color: silenciado ? TurmoraColors.muted : TurmoraColors.mint,
                  size: tamanho * 0.5,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Abre a folha inferior de ajustes de som, em português.
void mostrarFolhaDeSom(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    builder: (_) => const _FolhaDeSom(),
  );
}

class _FolhaDeSom extends StatelessWidget {
  const _FolhaDeSom();

  @override
  Widget build(BuildContext context) {
    final som = ServicoDeSom.instancia;
    return Container(
      decoration: const BoxDecoration(
        color: TurmoraColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(27)),
        border: Border(top: BorderSide(color: TurmoraColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
      child: SafeArea(
        top: false,
        child: AnimatedBuilder(
          animation: Listenable.merge([
            som.volume,
            som.mudo,
            som.musicaAtiva,
            som.climaAtual,
          ]),
          builder: (context, _) {
            final clima = som.climaAtual.value;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 18),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const Text(
                  'SOM DA TURMA',
                  style: TextStyle(
                    color: TurmoraColors.yellow,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.8,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Trilha e efeitos',
                  style: TextStyle(
                    color: TurmoraColors.paper,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  clima == null
                      ? 'A música ambiente acompanha cada jogo, baixinho, '
                            'para não atrapalhar a conversa.'
                      : 'Agora: ${clima.rotulo.toLowerCase()}. A música '
                            'acompanha cada jogo, baixinho, para não '
                            'atrapalhar a conversa.',
                  style: const TextStyle(
                    color: TurmoraColors.muted,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Icon(
                      som.mudo.value
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                      color: TurmoraColors.paper,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'Volume',
                      style: TextStyle(
                        color: TurmoraColors.paper,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${(som.volume.value * 100).round()}%',
                      style: const TextStyle(
                        color: TurmoraColors.muted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: som.volume.value,
                  activeColor: TurmoraColors.yellow,
                  inactiveColor: Colors.white.withValues(alpha: 0.14),
                  onChanged: som.mudo.value
                      ? null
                      : (valor) => som.definirVolume(valor),
                  onChangeEnd: som.mudo.value
                      ? null
                      : (_) => som.efeito(EfeitoSonoro.toque),
                ),
                _LinhaInterruptor(
                  icone: Icons.music_note_rounded,
                  titulo: 'Música ambiente',
                  subtitulo: 'Trilha de fundo de cada jogo',
                  valor: som.musicaAtiva.value,
                  aoMudar: som.definirMusicaAtiva,
                ),
                const SizedBox(height: 6),
                _LinhaInterruptor(
                  icone: Icons.volume_off_rounded,
                  titulo: 'Silenciar tudo',
                  subtitulo: 'Música e efeitos desligados',
                  valor: som.mudo.value,
                  aoMudar: (valor) => som.alternarMudo(valor),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LinhaInterruptor extends StatelessWidget {
  const _LinhaInterruptor({
    required this.icone,
    required this.titulo,
    required this.subtitulo,
    required this.valor,
    required this.aoMudar,
  });

  final IconData icone;
  final String titulo;
  final String subtitulo;
  final bool valor;
  final ValueChanged<bool> aoMudar;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: TurmoraColors.border),
          ),
          child: Icon(icone, color: TurmoraColors.mint, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: const TextStyle(
                  color: TurmoraColors.paper,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                subtitulo,
                style: const TextStyle(
                  color: TurmoraColors.muted,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
        _Interruptor(valor: valor, aoMudar: aoMudar),
      ],
    );
  }
}

/// Interruptor no estilo do app (evita depender do Switch do Material).
class _Interruptor extends StatelessWidget {
  const _Interruptor({required this.valor, required this.aoMudar});

  final bool valor;
  final ValueChanged<bool> aoMudar;

  @override
  Widget build(BuildContext context) {
    return TurmoraPressable(
      scale: 0.94,
      child: GestureDetector(
        onTap: () => aoMudar(!valor),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: 52,
          height: 30,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: valor
                ? TurmoraColors.yellow
                : Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: TurmoraColors.border),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: valor ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: valor ? TurmoraColors.ink : TurmoraColors.muted,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
