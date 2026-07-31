import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../models/weapon.dart';

/// Imagem pré-definida por tipo de arma, usada como preenchimento visual
/// enquanto o usuário não cadastra uma foto própria (ou como preview ao
/// escolher o tipo no formulário de cadastro).
///
/// Pistola, Revólver e Carabina/Fuzil usam silhuetas de domínio público
/// (ver `assets/images/weapons/ATTRIBUTIONS.md`); Espingarda não tinha uma
/// imagem livre no mesmo estilo disponível, então é desenhada em código.
class WeaponTypeArt extends StatelessWidget {
  final WeaponType type;
  final double padding;

  const WeaponTypeArt({super.key, required this.type, this.padding = 24});

  static const _assetByType = {
    WeaponType.pistola: 'assets/images/weapons/pistola.png',
    WeaponType.revolver: 'assets/images/weapons/revolver.png',
    WeaponType.carabina: 'assets/images/weapons/carabina.png',
  };

  @override
  Widget build(BuildContext context) {
    final asset = _assetByType[type];
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
      padding: EdgeInsets.all(padding),
      child: asset != null
          ? Image.asset(asset, color: Colors.white70, colorBlendMode: BlendMode.srcIn, fit: BoxFit.contain)
          : CustomPaint(painter: _ShotgunPainter(), child: const SizedBox.expand()),
    );
  }
}

/// Silhueta simples de espingarda em perfil, estilo flat, coerente com as
/// imagens em silhueta usadas para os demais tipos de arma.
class _ShotgunPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white70
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;
    final path = Path()
      // cano
      ..moveTo(w * 0.30, h * 0.42)
      ..lineTo(w * 0.95, h * 0.46)
      ..lineTo(w * 0.95, h * 0.52)
      ..lineTo(w * 0.30, h * 0.50)
      // corpo/ferrolho
      ..lineTo(w * 0.30, h * 0.58)
      ..lineTo(w * 0.46, h * 0.60)
      // gatilho e guarda-mato
      ..lineTo(w * 0.46, h * 0.68)
      ..cubicTo(w * 0.42, h * 0.74, w * 0.40, h * 0.78, w * 0.44, h * 0.80)
      ..lineTo(w * 0.50, h * 0.72)
      ..lineTo(w * 0.50, h * 0.62)
      // coronha
      ..lineTo(w * 0.34, h * 0.60)
      ..lineTo(w * 0.06, h * 0.88)
      ..lineTo(w * 0.04, h * 0.94)
      ..lineTo(w * 0.16, h * 0.94)
      ..lineTo(w * 0.38, h * 0.66)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
