import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../support/presentation/support_screen.dart';
import 'privacy_policy_screen.dart';
import '../../../shared/widgets/responsive_body.dart';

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

  Future<void> _sendEmail({String? subject}) async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'projetoarce@gmail.com',
      query: subject != null ? 'subject=${Uri.encodeComponent(subject)}' : null,
    );
    try {
      await launchUrl(uri);
    } catch (_) {}
  }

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
        padding: responsivePadding(context),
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
              'Carteira do CAC',
              style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          if (_version.isNotEmpty) ...[
            const SizedBox(height: 4),
            Center(
              child: Text(_version, style: const TextStyle(color: AppColors.textDisabled, fontSize: 12)),
            ),
          ],
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              'Seus documentos de Colecionador, Atirador Desportivo e Caçador '
              'organizados, com alertas de vencimento — tudo salvo apenas no '
              'seu aparelho, funcionando com ou sem internet.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5, height: 1.5),
            ),
          ),
          const SizedBox(height: 28),
          _tile(
            icon: Icons.favorite_rounded,
            title: 'Apoie o app',
            subtitle: 'Doe qualquer valor via PIX e mantenha o app no ar',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SupportScreen()),
            ),
          ),
          _tile(
            icon: Icons.privacy_tip_outlined,
            title: 'Política de Privacidade',
            subtitle: 'Nenhum dado sai do seu aparelho',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
            ),
          ),
          _tile(
            icon: Icons.handshake_outlined,
            title: 'Seja um apoiador',
            subtitle: 'Clubes, despachantes, advogados e lojas: anuncie aqui',
            onTap: () => _sendEmail(subject: 'Quero apoiar o Carteira do CAC'),
          ),
          _tile(
            icon: Icons.mail_outline_rounded,
            title: 'Fale conosco',
            subtitle: 'Sugestões, dúvidas e problemas',
            onTap: () => _sendEmail(subject: 'Carteira do CAC — contato'),
          ),
          _tile(
            icon: Icons.description_outlined,
            title: 'Licenças de código aberto',
            subtitle: 'Bibliotecas usadas neste aplicativo',
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'Carteira do CAC',
              applicationVersion: _version,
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
