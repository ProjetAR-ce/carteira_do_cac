import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/models/document_model.dart';

/// Selo de vencimento: ícone + texto + cor, para o status não depender só da
/// cor. "Vencido" é preenchido, para se destacar dos demais.
class StatusBadge extends StatelessWidget {
  final ExpiryStatus status;
  final bool compact;

  const StatusBadge({super.key, required this.status, this.compact = false});

  static IconData iconFor(ExpiryStatus status) {
    switch (status) {
      case ExpiryStatus.ok:
        return Icons.check_circle_rounded;
      case ExpiryStatus.warning:
        return Icons.schedule_rounded;
      case ExpiryStatus.alert:
        return Icons.notifications_active_rounded;
      case ExpiryStatus.urgent:
        return Icons.warning_rounded;
      case ExpiryStatus.expired:
        return Icons.cancel_rounded;
      case ExpiryStatus.noExpiry:
        return Icons.remove_circle_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final expired = status == ExpiryStatus.expired;
    final foreground = expired ? Colors.white : status.color;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 10, vertical: compact ? 3 : 5),
      decoration: BoxDecoration(
        // Fundo escuro em vez da própria cor clareada: garante o contraste.
        color: expired ? AppColors.statusExpiredFill : AppColors.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: expired ? AppColors.statusExpired : status.color.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconFor(status), size: compact ? 13 : 15, color: foreground),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              status.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: compact ? 12 : 13,
                height: 1.2,
                letterSpacing: 0,
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
