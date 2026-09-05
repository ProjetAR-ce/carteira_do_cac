import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Centraliza e limita a largura do conteúdo das telas.
///
/// Em celular (o caso normal) não muda nada: a tela é mais estreita que o
/// limite, então o conteúdo continua ocupando tudo. Em tablet, celular
/// deitado ou janela grande, evita os dois defeitos clássicos de um app de
/// formulário esticado: linhas de texto larguíssimas e campos/cards
/// perdidos num canto, com um vazio enorme do outro lado.
class ResponsiveBody extends StatelessWidget {
  /// Largura confortável de leitura para formulários e listas — um pouco
  /// maior que a de um celular grande, para não parecer apertado no tablet.
  static const double maxContentWidth = 620;

  final Widget child;
  final double maxWidth;

  const ResponsiveBody({super.key, required this.child, this.maxWidth = maxContentWidth});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Mesma ideia da [ResponsiveBody], porém como padding — é o jeito de
/// centralizar o conteúdo de uma lista rolável sem mexer na árvore de
/// widgets: em tela larga a sobra vira margem dos dois lados.
///
/// [horizontal], [top] e [bottom] são o espaçamento normal de celular;
/// a margem lateral só cresce quando a tela passa de [maxWidth].
EdgeInsets responsivePadding(
  BuildContext context, {
  double horizontal = 0,
  double top = 0,
  double bottom = 0,
  double maxWidth = ResponsiveBody.maxContentWidth,
}) {
  final side = math.max(horizontal, (MediaQuery.sizeOf(context).width - maxWidth) / 2);
  return EdgeInsets.fromLTRB(side, top, side, bottom);
}
