import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../models/weapon.dart';

/// Ilustração do tipo de arma enquanto não há foto. É um símbolo geométrico
/// próprio, desenhado em código, sem depender de imagem de terceiros.
///
/// Os tipos se distinguem pela forma e, com [showLabel], também pelo nome.
class WeaponTypeArt extends StatelessWidget {
  final WeaponType type;
  final double padding;
  final bool showLabel;

  const WeaponTypeArt({super.key, required this.type, this.padding = 24, this.showLabel = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      // Preenche o espaço do pai mesmo quando ele dá largura "solta".
      width: double.infinity,
      height: double.infinity,
      alignment: Alignment.center,
      decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
      padding: EdgeInsets.all(padding),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (type == WeaponType.outro)
              const Icon(Icons.inventory_2_outlined, color: AppColors.accentLight, size: 56)
            else
              CustomPaint(size: const Size(140, 70), painter: _SymbolPainter(type)),
            if (showLabel) ...[
              const SizedBox(height: 8),
              Text(
                type.label,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Formas básicas numa grade de 140 x 70, só o bastante para reconhecer o
/// tipo: retângulos arredondados, círculos e polígonos simples.
class _SymbolPainter extends CustomPainter {
  final WeaponType type;
  const _SymbolPainter(this.type);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 140, size.height / 70);
    final fill = Paint()..color = AppColors.accentLight;
    final line = Paint()
      ..color = AppColors.accentLight
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    void bar(double x, double y, double w, double h, [double r = 2]) =>
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)), fill);
    void shape(List<Offset> points) => canvas.drawPath(Path()..addPolygon(points, true), fill);
    void guard(double x, double y) => canvas.drawArc(Rect.fromLTWH(x, y, 18, 16), 0, 3.14, false, line);

    switch (type) {
      case WeaponType.pistola:
        bar(28, 12, 84, 15);
        bar(34, 29, 74, 5);
        shape(const [Offset(84, 34), Offset(106, 34), Offset(114, 64), Offset(92, 64)]);
        guard(65, 28);
      case WeaponType.revolver:
        bar(20, 14, 56, 9);
        bar(70, 26, 34, 6);
        canvas.drawCircle(const Offset(84, 21), 12, fill);
        shape(const [Offset(94, 14), Offset(106, 20), Offset(118, 60), Offset(100, 64), Offset(92, 30)]);
        guard(74, 30);
      case WeaponType.espingarda:
        bar(4, 26, 84, 5);
        bar(4, 33, 70, 5);
        bar(74, 26, 26, 13);
        shape(const [Offset(98, 27), Offset(136, 34), Offset(136, 52), Offset(98, 39)]);
        guard(80, 33);
      case WeaponType.carabina:
        bar(4, 27, 50, 5);
        bar(38, 24, 62, 14);
        bar(58, 14, 30, 6, 3);
        bar(70, 19, 5, 6, 0);
        shape(const [Offset(62, 38), Offset(74, 38), Offset(70, 58), Offset(58, 58)]);
        shape(const [Offset(98, 26), Offset(136, 30), Offset(136, 50), Offset(98, 38)]);
        guard(78, 32);
      case WeaponType.outro:
        break;
    }
  }

  @override
  bool shouldRepaint(_SymbolPainter old) => old.type != type;
}
