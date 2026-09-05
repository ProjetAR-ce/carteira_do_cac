import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../models/weapon.dart';

/// Imagem pré-definida por tipo de arma, usada como preenchimento visual
/// enquanto o usuário não cadastra uma foto própria (ou como preview ao
/// escolher o tipo no formulário de cadastro).
///
/// Todos os tipos com silhueta própria usam imagens com canal alfa (ver
/// `assets/images/weapons/ATTRIBUTIONS.md`); "Outro" não tem uma silhueta
/// específica e usa um ícone genérico.
class WeaponTypeArt extends StatelessWidget {
  final WeaponType type;
  final double padding;

  const WeaponTypeArt({super.key, required this.type, this.padding = 24});

  static const _assetByType = {
    WeaponType.pistola: 'assets/images/weapons/pistola.png',
    WeaponType.revolver: 'assets/images/weapons/revolver.png',
    WeaponType.carabina: 'assets/images/weapons/carabina.png',
    WeaponType.espingarda: 'assets/images/weapons/espingarda.png',
  };

  @override
  Widget build(BuildContext context) {
    final asset = _assetByType[type];
    return Container(
      // width/height infinity + alignment: sem isso, quando o pai dá
      // largura "solta" (ex: Column com crossAxisAlignment.start no card
      // da tela inicial), o Container encolhe pro tamanho da imagem e ela
      // gruda no canto superior-esquerdo em vez de preencher o quadrado.
      width: double.infinity,
      height: double.infinity,
      alignment: Alignment.center,
      decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
      padding: EdgeInsets.all(padding),
      child: asset != null
          ? Image.asset(asset, color: Colors.white70, colorBlendMode: BlendMode.srcIn, fit: BoxFit.contain)
          : const Center(child: Icon(Icons.security_rounded, color: Colors.white70, size: 48)),
    );
  }
}
