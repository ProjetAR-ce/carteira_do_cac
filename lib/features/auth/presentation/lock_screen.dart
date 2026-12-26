import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../core/theme/app_colors.dart';
import '../data/auth_service.dart';
import 'auth_prompt_screen.dart';
import 'pin_screen.dart';
import 'pin_setup_helper.dart';
import '../../../shared/widgets/responsive_body.dart';

/// Tela de bloqueio. Como rota (`/lock`), leva ao painel; com [onUnlocked],
/// é a cobertura do AppGate por cima do que a pessoa estava fazendo.
class LockScreen extends StatefulWidget {
  final VoidCallback? onUnlocked;
  const LockScreen({super.key, this.onUnlocked});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnim;
  bool _checkingAuth = true;
  bool _canBiometric = false;
  bool _hasPin = false;
  bool _unreadable = false;
  String _appVersion = '';

  @override
  void initState() {
    super.initState();
    if (widget.onUnlocked == null) AuthService.instance.sessionUnlocked = false;
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnim = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _controller.forward();
    _checkAuth();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _appVersion = info.version);
    }).catchError((_) {});
  }

  void _enter() {
    if (!mounted) return;
    AuthService.instance.sessionUnlocked = true;
    final onUnlocked = widget.onUnlocked;
    if (onUnlocked != null) {
      onUnlocked();
    } else {
      context.go('/dashboard');
    }
  }

  Future<void> _checkAuth() async {
    if (await AuthService.instance.isStorageUnreadable()) {
      if (!mounted) return;
      setState(() {
        _unreadable = true;
        _checkingAuth = false;
      });
      return;
    }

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
      _enter();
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
      if (mounted && !AuthService.instance.authInProgress) _authenticate();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _authenticate() async {
    final ok = await AuthService.instance.authenticateBiometric();
    if (!ok || !mounted) return;
    // Na cobertura, o AppGate fecha sozinho; a oferta de PIN fica para a
    // próxima abertura do app.
    if (widget.onUnlocked == null) await _backfillPinIfNeeded();
    _enter();
  }

  /// Quem ativou o bloqueio do celular antes desta versão nunca teve um PIN
  /// de backup cadastrado — aproveita este login (que acabou de funcionar)
  /// pra oferecer o cadastro, uma única vez, antes que a biometria falhe um
  /// dia e a pessoa fique sem como entrar.
  Future<void> _backfillPinIfNeeded() async {
    if (_hasPin) return;
    if (await AuthService.instance.hasSeenPinBackfillPrompt()) return;
    if (!mounted) return;

    final created = await ensureFallbackPin(
      context,
      explanation:
          'Seu bloqueio hoje usa só biometria/tela do celular, sem um PIN de backup do app. Se a biometria falhar algum dia, você fica sem como entrar. Quer cadastrar um PIN agora?',
      allowSkip: true,
    );
    await AuthService.instance.markPinBackfillPromptSeen();
    if (created && mounted) {
      await AuthService.instance.enableDeviceLock();
      setState(() => _hasPin = true);
    }
  }

  Future<void> _showPinEntry() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const PinScreen(mode: PinMode.verify)),
    );
    if (ok == true) _enter();
  }

  Future<void> _recover() async {
    if (await AuthService.instance.recoverUnreadableStorage()) {
      await _checkAuth();
    }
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
              padding: responsivePadding(context, horizontal: 32, maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 2),
                  _buildLogo(),
                  const SizedBox(height: 48),
                  if (_unreadable) ..._buildRecovery(),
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
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: [BoxShadow(color: AppColors.accent.withValues(alpha: 0.4), blurRadius: 24, offset: const Offset(0, 8))],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Image.asset('assets/icons/app_icon.png', width: 96, height: 96),
          ),
        ),
        const SizedBox(height: 24),
        const Text('Carteira do CAC', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.textPrimary, letterSpacing: -0.5)),
        const SizedBox(height: 8),
        const Text('Seus documentos em um só lugar', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: AppColors.textSecondary)),
      ],
    );
  }

  List<Widget> _buildRecovery() {
    return [
      const Text(
        'Não foi possível ler a proteção do app neste celular. Isso acontece, por exemplo, quando os dados vieram de outro aparelho. Seu acervo não foi apagado.\n\nConfirme o bloqueio do celular para entrar. Depois, crie um novo PIN.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 14, height: 1.4, color: AppColors.textSecondary),
      ),
      const SizedBox(height: 20),
      ElevatedButton.icon(
        onPressed: _recover,
        icon: const Icon(Icons.lock_open_rounded),
        label: const Text('Confirmar e entrar'),
      ),
    ];
  }

  Widget _buildBiometricButton() {
    return ElevatedButton.icon(
      onPressed: _authenticate,
      icon: const Icon(Icons.fingerprint_rounded, size: 22),
      label: const Text('Entrar com biometria'),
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
      child: Text(
        _appVersion.isEmpty ? 'Carteira do CAC' : 'Carteira do CAC v$_appVersion',
        style: const TextStyle(fontSize: 12, color: AppColors.textDisabled),
      ),
    );
  }
}
