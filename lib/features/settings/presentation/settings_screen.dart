import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/feedback.dart';
import '../../../shared/widgets/responsive_body.dart';
import '../../about/presentation/about_screen.dart';
import '../../about/presentation/privacy_policy_screen.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/presentation/pin_screen.dart';
import '../../auth/presentation/pin_setup_helper.dart';
import '../../backup/presentation/backup_screen.dart';
import '../../backup/presentation/providers/backup_provider.dart';
import '../../legal/presentation/terms_screen.dart';
import '../../sponsors/data/ad_metrics_preference.dart';
import '../data/data_wipe_service.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> with WidgetsBindingObserver {
  bool _authSetup = false;
  bool _deviceLock = false;
  bool _loading = true;
  bool _wiping = false;
  bool _notificationsAllowed = false;
  bool _adMetrics = false;
  String _version = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadSettings();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// A permissão pode ter mudado nos ajustes do celular.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadSettings();
  }

  Future<void> _loadSettings() async {
    final auth = await AuthService.instance.isAuthSetup();
    final deviceLock = await AuthService.instance.isBiometricEnabled();
    final notifications = await NotificationService.instance.hasPermission();
    final adMetrics = await AdMetricsPreference.instance.isEnabled();
    final info = await PackageInfo.fromPlatform();
    if (!mounted) return;
    setState(() {
      _authSetup = auth;
      _deviceLock = deviceLock;
      _notificationsAllowed = notifications;
      _adMetrics = adMetrics;
      _version = 'Versão ${info.version} (${info.buildNumber})';
      _loading = false;
    });
  }

  Future<void> _enableNotifications() async {
    final granted = await NotificationService.instance.requestPermission();
    if (!mounted) return;
    setState(() => _notificationsAllowed = granted);
    if (granted) {
      _showSnack('Avisos de vencimento ativados.');
      return;
    }
    // Depois de uma recusa o sistema não pergunta de novo: só pelos ajustes.
    final open = await confirmDialog(
      context,
      title: 'Ative nos ajustes do celular',
      message: Platform.isIOS
          ? 'Abra Ajustes, toque em Notificações e ligue "Permitir Notificações".'
          : 'Abra as Configurações do celular, entre em Apps, ${AppConstants.appName}, '
              'Notificações, e permita.',
      confirmLabel: Platform.isIOS ? 'Abrir Ajustes' : 'Entendi',
      cancelLabel: 'Fechar',
    );
    if (open && Platform.isIOS) await launchUrl(Uri.parse('app-settings:'));
  }

  Future<void> _setAdMetrics(bool value) async {
    await AdMetricsPreference.instance.setEnabled(value);
    if (mounted) setState(() => _adMetrics = value);
  }

  Future<void> _wipeData() async {
    if (!await confirmCurrentAuth(context) || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const _WipeDialog(),
    );
    if (confirmed != true) return;

    setState(() => _wiping = true);
    try {
      await DataWipeService.instance.wipe();
      await AuthService.instance.clearAuth();
      await AdMetricsPreference.instance.setEnabled(false);
      if (!mounted) return;
      refreshAllData(ref);
      _showSnack('Todos os seus dados foram apagados deste celular.');
      context.go('/lock');
    } catch (e) {
      debugPrint('Falha ao apagar os dados: $e');
      if (mounted) {
        setState(() => _wiping = false);
        _showSnack('Não foi possível apagar tudo. Tente de novo.');
      }
    }
  }

  void _open(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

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
    if (!ok) {
      _showSnack('Não foi possível confirmar o bloqueio do celular.');
      return;
    }
    // Mesma exigência da tela de primeira abertura: sem PIN de backup, uma
    // falha de biometria depois deixa a pessoa sem como entrar no app.
    if (!await AuthService.instance.hasPinConfigured()) {
      if (!mounted) return;
      final pinCreated = await ensureFallbackPin(context);
      if (!pinCreated || !mounted) return;
    }
    await AuthService.instance.enableDeviceLock();
    _loadSettings();
    _showSnack('Bloqueio do celular ativado!');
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
    if (confirm != true || !mounted) return;
    final removed = await removeProtection(context);
    if (!mounted) return;
    _loadSettings();
    _showSnack(removed ? 'Proteção removida.' : 'Proteção mantida: não foi possível confirmar que é você.');
  }

  void _showSnack(String msg) => showMessage(context, msg);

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
      body: _loading || _wiping
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : ListView(
              padding: responsivePadding(context, bottom: 24 + MediaQuery.paddingOf(context).bottom),
              children: [
                _sectionHeader('Segurança'),
                if (!_deviceLock)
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
                  icon: _notificationsAllowed
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                  title: _notificationsAllowed ? 'Avisos ativados' : 'Ativar avisos de vencimento',
                  subtitle: _notificationsAllowed
                      ? 'Com 90, 60, 30, 15 e 7 dias de antecedência, no dia e 7 dias depois de vencer'
                      : 'Este celular não está deixando o app avisar. Toque para permitir',
                  iconColor: _notificationsAllowed ? null : AppColors.statusWarning,
                  onTap: _notificationsAllowed ? null : _enableNotifications,
                ),
                const Divider(color: AppColors.border, height: 1),
                _sectionHeader('Seus dados'),
                _buildTile(
                  icon: Icons.save_alt_rounded,
                  title: 'Backup e troca de celular',
                  subtitle: 'Guarde uma cópia do acervo ou restaure a que você tem',
                  onTap: () => _open(const BackupScreen()),
                ),
                _buildTile(
                  icon: Icons.delete_forever_outlined,
                  title: 'Apagar todos os meus dados',
                  subtitle: 'Remove o acervo, os anexos, os avisos e o PIN deste celular',
                  iconColor: AppColors.statusUrgent,
                  onTap: _wipeData,
                ),
                const Divider(color: AppColors.border, height: 1),
                _sectionHeader('Anúncios'),
                SwitchListTile(
                  tileColor: AppColors.surfaceCard,
                  title: const Text('Permitir contagem de anúncios',
                      style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
                  subtitle: const Text(
                    'Conta só quando um anúncio aparece ou é tocado. Nada do seu acervo é enviado.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  value: _adMetrics,
                  onChanged: _setAdMetrics,
                ),
                const Divider(color: AppColors.border, height: 1),
                _sectionHeader('Sobre'),
                _buildTile(
                  icon: Icons.info_outline_rounded,
                  title: 'Sobre o ${AppConstants.appName}',
                  subtitle: _version,
                  onTap: () => _open(const AboutScreen()),
                ),
                _buildTile(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Política de Privacidade',
                  subtitle: 'O que fica no celular e o que sai dele',
                  onTap: () => _open(const PrivacyPolicyScreen()),
                ),
                _buildTile(
                  icon: Icons.description_outlined,
                  title: 'Termos de Uso',
                  subtitle: 'Regras de uso do app',
                  onTap: () => _open(const TermsScreen()),
                ),
                if (_authSetup)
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

/// Exige digitar a palavra: apagar não tem volta e um toque errado não pode
/// bastar.
class _WipeDialog extends StatefulWidget {
  const _WipeDialog();

  @override
  State<_WipeDialog> createState() => _WipeDialogState();
}

class _WipeDialogState extends State<_WipeDialog> {
  static const _word = 'APAGAR';
  bool _matches = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      backgroundColor: AppColors.surfaceCard,
      title: const Text('Apagar todos os seus dados?', style: TextStyle(color: AppColors.textPrimary)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tudo o que está guardado no app será apagado: armas, documentos, fotos, PDFs, '
            'frequências, avisos e o PIN. Os dados saem deste celular. Não dá para desfazer, e nós não temos cópia. Arquivos de '
            'backup que você guardou em outros lugares continuam lá.\n\n'
            'Se pode precisar dos dados, faça um backup antes.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          const Text(
            'Para confirmar, digite $_word:',
            style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          TextField(
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
            style: const TextStyle(color: AppColors.textPrimary),
            decoration: const InputDecoration(hintText: _word),
            onChanged: (v) => setState(() => _matches = v.trim().toUpperCase() == _word),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        TextButton(
          onPressed: _matches ? () => Navigator.pop(context, true) : null,
          style: TextButton.styleFrom(foregroundColor: AppColors.statusUrgent),
          child: const Text('Apagar tudo'),
        ),
      ],
    );
  }
}
