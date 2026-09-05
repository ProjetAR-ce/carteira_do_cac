import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/theme/app_colors.dart';
import '../../about/presentation/about_screen.dart';
import '../../ammo/presentation/providers/ammo_provider.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/presentation/pin_screen.dart';
import '../../auth/presentation/pin_setup_helper.dart';
import '../../backup/data/backup_service.dart';
import '../../documents/presentation/providers/document_provider.dart';
import '../../habituality/presentation/providers/habituality_provider.dart';
import '../../renewal/presentation/providers/renewal_provider.dart';
import '../../weapons/presentation/providers/weapon_provider.dart';
import '../../../shared/widgets/responsive_body.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _authSetup = false;
  bool _loading = true;
  bool _backupBusy = false;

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

  /// Pede a senha do backup. Em [confirm], exige digitar duas vezes (export).
  Future<String?> _askPassword({required String title, bool confirm = false}) {
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: Text(title, style: const TextStyle(color: AppColors.textPrimary, fontSize: 17)),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (confirm)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Essa senha protege o arquivo do backup. Sem ela não é possível restaurar — anote em lugar seguro.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                ),
              TextFormField(
                controller: passCtrl,
                obscureText: true,
                autofocus: true,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(labelText: 'Senha do backup'),
                validator: (v) => (v == null || v.length < 6) ? 'Mínimo de 6 caracteres' : null,
              ),
              if (confirm) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: confirmCtrl,
                  obscureText: true,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(labelText: 'Repita a senha'),
                  validator: (v) => v != passCtrl.text ? 'As senhas não conferem' : null,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(ctx, passCtrl.text);
            },
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportBackup() async {
    final password = await _askPassword(title: 'Exportar backup', confirm: true);
    if (password == null) return;
    setState(() => _backupBusy = true);
    try {
      final file = await BackupService.instance.export(password);
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Backup do Carteira do CAC — guarde este arquivo e a senha em local seguro.',
      );
    } catch (e) {
      _showSnack('Erro ao exportar: $e');
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Future<void> _importBackup() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: const Text('Restaurar backup?', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text(
          'TODOS os dados atuais (armas, documentos, habitualidade, munição) serão substituídos pelo conteúdo do backup. Essa ação não pode ser desfeita.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.statusUrgent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Substituir tudo'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final result = await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
    final bytes = result?.files.single.bytes;
    if (bytes == null) return;
    if (!mounted) return;

    final password = await _askPassword(title: 'Senha do backup');
    if (password == null) return;

    setState(() => _backupBusy = true);
    try {
      await BackupService.instance.import(bytes, password);
      ref.invalidate(weaponsProvider);
      ref.invalidate(generalDocumentsProvider);
      ref.invalidate(expiringSoonProvider);
      ref.invalidate(allDocumentsProvider);
      ref.invalidate(ammoEntriesProvider);
      ref.invalidate(habitualityYearsProvider);
      ref.invalidate(renewalTasksProvider);
      ref.invalidate(renewalContactsProvider);
      _showSnack('Backup restaurado com sucesso!');
    } on BackupException catch (e) {
      _showSnack(e.message);
    } catch (e) {
      _showSnack('Erro ao restaurar: $e');
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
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
              padding: responsivePadding(context),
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
                  subtitle: 'Avisos com 90, 60, 30, 15 e 7 dias de antecedência',
                  onTap: null,
                ),
                const Divider(color: AppColors.border, height: 1),
                _sectionHeader('Backup'),
                _buildTile(
                  icon: Icons.upload_file_rounded,
                  title: 'Exportar backup',
                  subtitle: 'Arquivo criptografado com todo o acervo, fotos e PDFs',
                  onTap: _backupBusy ? null : _exportBackup,
                ),
                _buildTile(
                  icon: Icons.settings_backup_restore_rounded,
                  title: 'Restaurar backup',
                  subtitle: 'Troca de celular? Importe o arquivo .cacbkp aqui',
                  onTap: _backupBusy ? null : _importBackup,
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
