import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Mensagem curta no rodapé, sem empilhar várias em sequência.
void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Compartilha mostrando mensagem se o celular não conseguir abrir o menu.
Future<void> shareSafely(BuildContext context, Future<void> Function() share) async {
  try {
    await share();
  } catch (_) {
    if (context.mounted) showMessage(context, 'Não foi possível compartilhar agora. Tente de novo.');
  }
}

/// Pergunta de confirmação. Fechar tocando fora vale como "não".
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancelar',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      backgroundColor: AppColors.surfaceCard,
      title: Text(title, style: const TextStyle(color: AppColors.textPrimary)),
      content: Text(message, style: const TextStyle(color: AppColors.textSecondary)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(cancelLabel)),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(64, 48),
            backgroundColor: destructive ? AppColors.statusUrgent : AppColors.accent,
            foregroundColor: AppColors.textOnAccent,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Falha ao carregar algo, em linguagem de gente e com saída.
class ErrorNotice extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const ErrorNotice({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline_rounded, size: 40, color: AppColors.statusUrgent),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 20),
              label: const Text('Tentar de novo'),
            ),
          ],
        ],
      ),
    );
  }
}
