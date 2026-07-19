import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../data/auth_service.dart';
import 'auth_prompt_screen.dart';
import 'pin_screen.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnim;
  bool _checkingAuth = true;
  bool _canBiometric = false;
  bool _hasPin = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnim = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _controller.forward();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final hasAuth = await AuthService.instance.isAuthSetup();
    // Não restringimos a checagem de hardware biométrico aqui: o próprio
    // celular pode só ter PIN/padrão (sem digital/face), e o
    // authenticateBiometric() com biometricOnly:false já sabe cair para
    // esses métodos. O que decide se mostramos o botão é a escolha do
    // usuário (bioEnabled), não a presença de hardware biométrico.
    final bioEnabled = await AuthService.instance.isBiometricEnabled();
    final hasPin = await AuthService.instance.hasPinConfigured();

    if (!mounted) return;

    if (!hasAuth) {
      final seenPrompt = await AuthService.instance.hasSeenAuthPrompt();
      if (!mounted) return;
      if (!seenPrompt) {
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AuthPromptScreen()),
        );
        if (!mounted) return;
      }
      context.go('/dashboard');
      return;
    }

    setState(() {
      _canBiometric = bioEnabled;
      _hasPin = hasPin;
      _checkingAuth = false;
    });

    // Auto-trigger biometric if available
    if (_canBiometric) {
      await Future.delayed(const Duration(milliseconds: 300));
      if (mounted) _authenticate();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _authenticate() async {
    final ok = await AuthService.instance.authenticateBiometric();
    if (ok && mounted) context.go('/dashboard');
  }

  Future<void> _showPinEntry() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const PinScreen(mode: PinMode.verify)),
    );
    if (ok == true && mounted) context.go('/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingAuth) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
      );
    }

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 2),
                  _buildLogo(),
                  const SizedBox(height: 48),
                  if (_canBiometric) _buildBiometricButton(),
                  if (_canBiometric && _hasPin) const SizedBox(height: 16),
                  if (_hasPin) _buildPinButton(),
                  const Spacer(flex: 3),
                  _buildFooter(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return Column(
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            gradient: AppColors.accentGradient,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [BoxShadow(color: AppColors.accent.withValues(alpha: 0.4), blurRadius: 24, offset: const Offset(0, 8))],
          ),
          child: const Icon(Icons.shield_rounded, size: 52, color: AppColors.textOnAccent),
        ),
        const SizedBox(height: 24),
        const Text('Carteira CAC', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.textPrimary, letterSpacing: -0.5)),
        const SizedBox(height: 8),
        const Text('Seus documentos, sempre seguros', style: TextStyle(fontSize: 15, color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _buildBiometricButton() {
    return ElevatedButton.icon(
      onPressed: _authenticate,
      icon: const Icon(Icons.fingerprint_rounded, size: 22),
      label: const Text('Entrar com Biometria'),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.textOnAccent,
        minimumSize: const Size(double.infinity, 56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildPinButton() {
    return OutlinedButton.icon(
      onPressed: _showPinEntry,
      icon: const Icon(Icons.lock_outline_rounded, size: 20),
      label: const Text('Usar PIN'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textSecondary,
        side: const BorderSide(color: AppColors.border),
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  Widget _buildFooter() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Text('Carteira CAC v1.0.0', style: TextStyle(fontSize: 12, color: AppColors.textDisabled)),
    );
  }
}
