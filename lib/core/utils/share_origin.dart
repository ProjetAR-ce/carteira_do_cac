import 'package:flutter/widgets.dart';

/// De onde o menu de compartilhar "nasce" na tela. No iPad é obrigatório: sem
/// isso o sistema recusa abrir o menu. Nos demais aparelhos é ignorado.
Rect shareOrigin(BuildContext context) {
  final box = context.findRenderObject();
  if (box is RenderBox && box.hasSize && !box.size.isEmpty) {
    final screen = Offset.zero & MediaQuery.sizeOf(context);
    final visible = (box.localToGlobal(Offset.zero) & box.size).intersect(screen);
    if (visible.width > 0 && visible.height > 0) return visible;
  }
  return const Rect.fromLTWH(0, 0, 1, 1);
}
