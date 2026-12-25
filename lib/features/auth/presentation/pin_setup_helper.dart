import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../data/auth_service.dart';
import 'pin_screen.dart';

/// Confirma que quem está mexendo na proteção é o dono: pede o bloqueio do
/// celular (se ativo) e, se não der certo, o PIN do app. Sem proteção
/// configurada, responde `true` direto.
Future<bool> confirmCurrentAuth(BuildContext context) async {
  final auth = AuthService.instance;
  if (!await auth.isAuthSetup()) return true;
  if (await auth.isBiometricEnabled() && await auth.authenticateBiometric()) return true;
  if (!await auth.hasPinConfigured() || !context.mounted) return false;
  final ok = await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => const PinScreen(mode: PinMode.verify)),
  );
  return ok == true;
}

/// Remove PIN e bloqueio, exigindo antes a autenticação atual.
/// Retorna `true` só se a proteção foi mesmo removida.
Future<bool> removeProtection(BuildContext context) async {
  if (!await confirmCurrentAuth(context)) return false;
  await AuthService.instance.clearAuth();
  // Foi uma escolha da pessoa: não perguntar de novo na próxima abertura.
  await AuthService.instance.markAuthPromptSeen();
  return true;
}

/// Garante que exista um PIN de backup cadastrado antes de habilitar o
/// bloqueio por biometria/tela do celular — sem isso, se a biometria falhar
/// ou for alterada no aparelho, a pessoa fica sem nenhum jeito de entrar no
/// app. Mostra uma explicação rápida e leva pro cadastro do PIN.
///
/// Só chame logo depois de uma autenticação bem-sucedida: aqui o cadastro não
/// volta a pedir a autenticação atual.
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
            'Se a biometria ou o bloqueio do celular falharem, é com esse PIN que você continua entrando no app. Leva 10 segundos.',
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
    MaterialPageRoute(
      builder: (_) => const PinScreen(mode: PinMode.setup, alreadyAuthenticated: true),
    ),
  );
  return ok == true;
}
