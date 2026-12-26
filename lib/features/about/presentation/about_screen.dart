import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/responsive_body.dart';
import '../../legal/presentation/terms_screen.dart';
import '../../support/presentation/support_entry.dart';
import 'privacy_policy_screen.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _version = 'Versão ${info.version} (${info.buildNumber})');
    });
  }

  Future<void> _launch(Uri uri, String fallback) async {
    final messenger = ScaffoldMessenger.of(context);
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (ok || !mounted) return;
    messenger.showSnackBar(SnackBar(
      content: Text('Não foi possível abrir. Endereço: $fallback',
          style: const TextStyle(color: AppColors.textPrimary)),
      backgroundColor: AppColors.surfaceCard,
    ));
  }

  Future<void> _sendEmail(String subject) => _launch(
        Uri(
          scheme: 'mailto',
          path: AppConstants.contactEmail,
          query: 'subject=${Uri.encodeComponent(subject)}',
        ),
        AppConstants.contactEmail,
      );

  void _open(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Sobre'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: ListView(
        padding: responsivePadding(context, bottom: 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          const SizedBox(height: 28),
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset('assets/icons/app_icon.png', width: 84, height: 84),
            ),
          ),
          const SizedBox(height: 14),
          const Center(
            child: Text(
              AppConstants.appName,
              style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          if (_version.isNotEmpty) ...[
            const SizedBox(height: 4),
            Center(
              child: Text(_version, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            ),
          ],
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              'Seus documentos de Colecionador, Atirador Desportivo e Caçador '
              'organizados, com alertas de vencimento. Seu acervo fica salvo '
              'neste aparelho, com ou sem internet.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5, height: 1.5),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: const Text(
                'App privado, sem vínculo com órgão público. Ele organiza cópias e não emite '
                'documento oficial.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.45),
              ),
            ),
          ),
          const SizedBox(height: 20),
          _tile(
            icon: Icons.gavel_rounded,
            title: 'Termos de Uso',
            subtitle: 'Regras de uso do app',
            onTap: () => _open(const TermsScreen()),
          ),
          _tile(
            icon: Icons.privacy_tip_outlined,
            title: 'Política de Privacidade',
            subtitle: 'O que fica no aparelho e o que sai dele',
            onTap: () => _open(const PrivacyPolicyScreen()),
          ),
          _tile(
            icon: Icons.account_balance_outlined,
            title: 'Site oficial',
            subtitle: 'Regras e serviços para CAC, em gov.br/pf',
            onTap: () => _launch(
              Uri.parse('https://www.gov.br/pf/pt-br/assuntos/armas'),
              'www.gov.br/pf',
            ),
          ),
          _tile(
            icon: Icons.mail_outline_rounded,
            title: 'Fale conosco',
            subtitle: AppConstants.contactEmail,
            onTap: () => _sendEmail('${AppConstants.appName}: contato'),
          ),
          _tile(
            icon: Icons.campaign_outlined,
            title: 'Publicidade',
            subtitle: 'Para clubes de tiro e despachantes',
            onTap: () => _sendEmail('Publicidade no ${AppConstants.appName}'),
          ),
          SupportEntry(
            builder: (_, open) => _tile(
              icon: Icons.favorite_border_rounded,
              title: SupportEntry.label,
              subtitle: 'Voluntário, pago pela loja de aplicativos',
              onTap: open,
            ),
          ),
          _tile(
            icon: Icons.description_outlined,
            title: 'Licenças de código aberto',
            subtitle: 'Bibliotecas usadas neste aplicativo',
            onTap: () => showLicensePage(
              context: context,
              applicationName: AppConstants.appName,
              applicationVersion: _version,
            ),
          ),
          const SizedBox(height: 24),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              '${AppConstants.companyName}\n'
              'CNPJ ${AppConstants.companyCnpj}\n'
              '${AppConstants.companyAddress}',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.5),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _tile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      tileColor: AppColors.surfaceCard,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppColors.accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppColors.accent, size: 20),
      ),
      title: Text(title, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textDisabled),
      onTap: onTap,
    );
  }
}
