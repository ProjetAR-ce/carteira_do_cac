import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../about/presentation/about_screen.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/presentation/pin_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _authSetup = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final auth = await AuthService.instance.isAuthSetup();
    if (mounted) {
      setState(() {
        _authSetup = auth;
        _loading = false;
      });
    }
  }

  Future<void> _setupPin() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const PinScreen(mode: PinMode.setup)),
    );
    if (ok == true && mounted) {
      _loadSettings();
      _showSnack('PIN configurado com sucesso!');
    }
  }

  Future<void> _useDeviceLock() async {
    final ok = await AuthService.instance.authenticateBiometric();
    if (!mounted) return;
    if (ok) {
      await AuthService.instance.enableDeviceLock();
      _loadSettings();
      _showSnack('Bloqueio do celular ativado!');
    } else {
      _showSnack('Não foi possível confirmar o bloqueio do celular.');
    }
  }

  Future<void> _disableAuth() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: const Text('Remover PIN?', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text(
          'Seu aplicativo ficará sem proteção por PIN ou biometria.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remover', style: TextStyle(color: AppColors.statusUrgent)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await AuthService.instance.clearAuth();
      if (mounted) {
        _loadSettings();
        _showSnack('Autenticação removida.');
      }
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.surfaceCard),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Configurações'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : ListView(
              children: [
                _sectionHeader('Segurança'),
                if (!_authSetup)
                  _buildTile(
                    icon: Icons.fingerprint_rounded,
                    title: 'Usar bloqueio do celular',
                    subtitle: 'Protege o app com a biometria ou PIN/padrão do aparelho',
                    onTap: _useDeviceLock,
                  ),
                _buildTile(
                  icon: Icons.pin_rounded,
                  title: _authSetup ? 'Alterar PIN' : 'Configurar PIN do app',
                  subtitle: _authSetup ? 'PIN de 4 dígitos ativo' : 'Proteja o app com um PIN próprio, separado do celular',
                  onTap: _setupPin,
                ),
                if (_authSetup)
                  _buildTile(
                    icon: Icons.no_encryption_outlined,
                    title: 'Remover autenticação',
                    subtitle: 'Desativa PIN e bloqueio do celular',
                    iconColor: AppColors.statusUrgent,
                    onTap: _disableAuth,
                  ),
                const Divider(color: AppColors.border, height: 1),
                _sectionHeader('Notificações'),
                _buildTile(
                  icon: Icons.notifications_active_outlined,
                  title: 'Alertas de vencimento',
                  subtitle: 'Avisos com 90, 60, 30 e 15 dias de antecedência',
                  onTap: null,
                ),
                const Divider(color: AppColors.border, height: 1),
                _sectionHeader('Sobre'),
                _buildTile(
                  icon: Icons.info_outline_rounded,
                  title: 'Sobre o Carteira do CAC',
                  subtitle: 'Versão, política de privacidade e contato',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AboutScreen()),
                  ),
                ),
                _buildTile(
                  icon: Icons.logout_rounded,
                  title: 'Bloquear app',
                  subtitle: 'Voltar para a tela de bloqueio',
                  iconColor: AppColors.statusWarning,
                  onTap: () => context.go('/lock'),
                ),
              ],
            ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: AppColors.textDisabled,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildTile({
    required IconData icon,
    required String title,
    required String subtitle,
    Color? iconColor,
    VoidCallback? onTap,
  }) {
    return ListTile(
      tileColor: AppColors.surfaceCard,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: (iconColor ?? AppColors.accent).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor ?? AppColors.accent, size: 20),
      ),
      title: Text(title, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
      trailing: onTap != null ? const Icon(Icons.chevron_right_rounded, color: AppColors.textDisabled) : null,
      onTap: onTap,
    );
  }
}
