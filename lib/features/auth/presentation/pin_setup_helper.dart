import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import 'pin_screen.dart';

/// Garante que exista um PIN de backup cadastrado antes de habilitar o
/// bloqueio por biometria/tela do celular — sem isso, se a biometria falhar
/// ou for alterada no aparelho, a pessoa fica sem nenhum jeito de entrar no
/// app. Mostra uma explicação rápida e leva pro cadastro do PIN.
///
/// Retorna `true` só se o PIN ficou configurado ao final (ou a pessoa pulou
/// com [allowSkip], nesse caso retorna `false`).
Future<bool> ensureFallbackPin(
  BuildContext context, {
  String? explanation,
  bool allowSkip = false,
}) async {
  final proceed = await showDialog<bool>(
    context: context,
    barrierDismissible: allowSkip,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surfaceCard,
      title: const Text('Crie um PIN de backup', style: TextStyle(color: AppColors.textPrimary)),
      content: Text(
        explanation ??
            'Se a biometria ou o bloqueio do celular falharem, esse PIN é o que vai te deixar continuar entrando no app. Leva 10 segundos.',
        style: const TextStyle(color: AppColors.textSecondary),
      ),
      actions: [
        if (allowSkip)
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Mais tarde')),
        ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Criar PIN')),
      ],
    ),
  );
  if (proceed != true || !context.mounted) return false;

  final ok = await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => const PinScreen(mode: PinMode.setup)),
  );
  return ok == true;
}
