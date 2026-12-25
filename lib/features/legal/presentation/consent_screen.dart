import 'package:flutter/material.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/responsive_body.dart';
import '../../about/presentation/privacy_policy_screen.dart';
import '../../sponsors/data/ad_metrics_preference.dart';
import '../data/consent_service.dart';
import '../data/legal_texts.dart';
import 'terms_screen.dart';

/// Primeira tela do app e de cada versão nova dos termos. Ela mesma grava o
/// aceite; [onAccepted] só é chamado depois que a gravação deu certo.
class ConsentScreen extends StatefulWidget {
  final VoidCallback onAccepted;

  /// Troca o serviço nos testes.
  final ConsentService? service;
  final AdMetricsPreference? adMetrics;

  const ConsentScreen({super.key, required this.onAccepted, this.service, this.adMetrics});

  @override
  State<ConsentScreen> createState() => _ConsentScreenState();
}

class _ConsentScreenState extends State<ConsentScreen> {
  bool _adult = false;
  bool _terms = false;
  bool _countAds = false;
  bool _saving = false;

  AdMetricsPreference get _adMetrics => widget.adMetrics ?? AdMetricsPreference.instance;

  @override
  void initState() {
    super.initState();
    // Num novo aceite, mostra a escolha que a pessoa já tinha feito.
    _adMetrics.isEnabled().then((enabled) {
      if (enabled && mounted) setState(() => _countAds = true);
    });
  }

  static const _points = [
    (Icons.phone_android_rounded, 'Seus dados, seu backup', LegalTexts.dataLossNotice),
    (
      Icons.badge_outlined,
      'Cópias organizadas num só lugar',
      'O app guarda cópias e não emite documento oficial. ${LegalTexts.galleryNote}',
    ),
    (
      Icons.event_available_outlined,
      'Os alertas são uma ajuda',
      'Confira sempre a data impressa no documento.',
    ),
    (
      Icons.campaign_outlined,
      'Gratuito, com publicidade',
      'Mostramos anúncios de clubes e despachantes. Seu acervo não é usado para escolher o anúncio.',
    ),
  ];

  Future<void> _accept() async {
    setState(() => _saving = true);
    try {
      await _adMetrics.setEnabled(_countAds);
      await (widget.service ?? ConsentService.instance).accept();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
          'Não foi possível gravar sua escolha. Veja se há espaço livre no celular e tente de novo.',
          style: TextStyle(color: AppColors.textPrimary),
        ),
        backgroundColor: AppColors.surfaceCard,
      ));
      return;
    }
    if (mounted) widget.onAccepted();
  }

  void _open(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final ready = _adult && _terms && !_saving;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: responsivePadding(context, horizontal: 24, top: 28, bottom: 12),
                  children: [
                    const Text(
                      AppConstants.appName,
                      style: TextStyle(color: AppColors.accent, fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Semantics(
                      header: true,
                      child: const Text(
                        'Antes de começar',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    for (final (icon, title, text) in _points) _point(icon, title, text),
                    const SizedBox(height: 4),
                    _link('Ler os Termos de Uso', const TermsScreen()),
                    _link('Ler a Política de Privacidade', const PrivacyPolicyScreen()),
                    const SizedBox(height: 8),
                    _check(
                      value: _adult,
                      text: 'Tenho 18 anos ou mais.',
                      onChanged: (v) => setState(() => _adult = v),
                    ),
                    _check(
                      value: _terms,
                      text: 'Li e aceito os Termos de Uso e estou ciente da Política de Privacidade.',
                      onChanged: (v) => setState(() => _terms = v),
                    ),
                    const Divider(color: AppColors.border, height: 24),
                    _check(
                      value: _countAds,
                      text: 'Opcional: permitir contar quando um anúncio aparece ou é tocado.',
                      detail: 'O servidor registra o anúncio, o estado aproximado e um código que muda '
                          'todo dia. Você pode mudar isso em Configurações.',
                      onChanged: (v) => setState(() => _countAds = v),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: responsivePadding(context, horizontal: 24, top: 8, bottom: 16),
                child: ElevatedButton(
                  onPressed: ready ? _accept : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.textOnAccent,
                    disabledBackgroundColor: AppColors.surfaceCard,
                    disabledForegroundColor: AppColors.textSecondary,
                    minimumSize: const Size(double.infinity, 52),
                  ),
                  child: const Text('Aceitar e continuar', textAlign: TextAlign.center),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _point(IconData icon, String title, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.accent, size: 24),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    text,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _link(String label, Widget screen) => Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => _open(screen),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.accent,
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 4),
          ),
          icon: const Icon(Icons.description_outlined, size: 20),
          label: Text(label),
        ),
      );

  Widget _check({
    required bool value,
    required String text,
    required ValueChanged<bool> onChanged,
    String? detail,
  }) =>
      Material(
        type: MaterialType.transparency,
        child: CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          activeColor: AppColors.accent,
          checkColor: AppColors.textOnAccent,
          side: const BorderSide(color: AppColors.textSecondary, width: 2),
          value: value,
          onChanged: _saving ? null : (v) => onChanged(v ?? false),
          title: Text(text, style: const TextStyle(color: AppColors.textPrimary, fontSize: 15, height: 1.35)),
          subtitle: detail == null
              ? null
              : Text(detail, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.35)),
        ),
      );
}
