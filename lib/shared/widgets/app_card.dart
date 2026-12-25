import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Cartão padrão do app. Ocupa toda a largura disponível e mostra o efeito
/// de toque por cima do fundo quando tem [onTap].
class AppCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;

  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.all(14),
    this.color = AppColors.surfaceCard,
    this.borderColor = AppColors.border,
  });

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: color,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: borderColor),
        ),
        child: onTap == null && onLongPress == null
            ? content
            : InkWell(onTap: onTap, onLongPress: onLongPress, child: content),
      ),
    );
  }
}

/// Lista vazia: diz o que falta, para que serve e já traz o botão da ação.
class EmptyCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  const EmptyCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Icon(icon, size: 40, color: AppColors.textDisabled),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: onAction,
            icon: const Icon(Icons.add_rounded, size: 20),
            label: Text(actionLabel, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}

/// Título de seção com o botão "Adicionar" ao lado. Com fonte grande o botão
/// desce para a linha de baixo em vez de espremer o título.
class SectionHeader extends StatelessWidget {
  final String title;

  /// O que o leitor de tela fala no botão, ex: "Adicionar arma".
  final String? addSemantics;
  final VoidCallback? onAdd;

  const SectionHeader({super.key, required this.title, this.onAdd, this.addSemantics});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
          ),
          if (onAdd != null)
            TextButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded, size: 20, color: AppColors.accent),
              label: Text(
                'Adicionar',
                semanticsLabel: addSemantics,
                style: const TextStyle(color: AppColors.accent, fontSize: 14),
              ),
            ),
        ],
      ),
    );
  }
}
