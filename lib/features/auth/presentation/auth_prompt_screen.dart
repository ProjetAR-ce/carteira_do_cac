import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../data/auth_service.dart';
import 'pin_screen.dart';
import 'pin_setup_helper.dart';

/// Tela exibida uma única vez, na primeira abertura do app, perguntando
/// se a pessoa quer proteger o app usando a biometria/PIN/padrão que já
/// existem no celular — sem precisar cadastrar um PIN separado do app.
class AuthPromptScreen extends StatefulWidget {
  const AuthPromptScreen({super.key});

  @override
  State<AuthPromptScreen> createState() => _AuthPromptScreenState();
}

class _AuthPromptScreenState extends State<AuthPromptScreen> {
  bool _loading = false;

  Future<void> _useDeviceLock() async {
    setState(() => _loading = true);
    final ok = await AuthService.instance.authenticateBiometric();
    if (!mounted) return;
    setState(() => _loading = false);
    if (!ok) {
      _showNoDeviceLockDialog();
      return;
    }
    // A biometria/tela do celular pode falhar ou mudar depois — sem um PIN
    // de backup do próprio app, a pessoa fica sem nenhum jeito de entrar.
    // Por isso o PIN é obrigatório aqui, não opcional.
    if (!await AuthService.instance.hasPinConfigured()) {
      if (!mounted) return;
      final pinCreated = await ensureFallbackPin(context);
      if (!pinCreated || !mounted) return;
    }
    try {
      await AuthService.instance.enableDeviceLock();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível ativar a proteção. Tente novamente.')),
        );
      }
      return;
    }
    await AuthService.instance.markAuthPromptSeen();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _skip() async {
    await AuthService.instance.markAuthPromptSeen();
    if (mounted) Navigator.of(context).pop();
  }

  void _showNoDeviceLockDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: const Text('Nenhum bloqueio encontrado', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text(
          'Não conseguimos usar o bloqueio do celular (pode não haver PIN, padrão ou biometria configurados no aparelho). Você pode configurar um nas opções do celular, ou criar um PIN só para este app.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final ok = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => const PinScreen(mode: PinMode.setup)),
              );
              await AuthService.instance.markAuthPromptSeen();
              if (ok == true && mounted) Navigator.of(context).pop();
            },
            child: const Text('Criar PIN do app'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Container(
          decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      gradient: AppColors.accentGradient,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [BoxShadow(color: AppColors.accent.withValues(alpha: 0.4), blurRadius: 24, offset: const Offset(0, 8))],
                    ),
                    child: const Icon(Icons.fingerprint_rounded, size: 44, color: AppColors.textOnAccent),
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Proteger a Carteira do CAC?',
                    style: TextStyle(color: AppColors.textPrimary, fontSize: 22, fontWeight: FontWeight.w700),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Use a biometria ou o bloqueio de tela do seu celular para impedir que outras pessoas abram seus documentos e dados de armas.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.4),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 40),
                  ElevatedButton.icon(
                    onPressed: _loading ? null : _useDeviceLock,
                    icon: _loading
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textOnAccent),
                          )
                        : const Icon(Icons.lock_rounded),
                    label: const Text('Usar bloqueio do celular'),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _loading ? null : _skip,
                    child: const Text('Agora não', style: TextStyle(color: AppColors.textSecondary)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
