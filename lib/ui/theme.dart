/// Texto corrido compartilhado das telas do jogo.
///
/// O antigo tema da Mansão (pintura clássica, vermelho/dourado, retratos)
/// saiu junto com os demais jogos em 2026-12-17. Restou só o [BodyText],
/// usado pela tela do Complete a frase; a identidade da plataforma vive
/// em `brand.dart` e a arte do jogo, na própria tela dele.
library;

import 'package:material_ui/material_ui.dart';

class BodyText extends StatelessWidget {
  const BodyText(
    this.text, {
    super.key,
    this.size = 16,
    this.muted = false,
    this.align = TextAlign.center,
  });
  final String text;
  final double size;
  final bool muted;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: align,
      style: TextStyle(
        fontFamily: 'serif',
        fontSize: size,
        height: 1.45,
        color: muted ? const Color(0xFFC4B294) : const Color(0xFFF6EDD8),
      ),
    );
  }
}
