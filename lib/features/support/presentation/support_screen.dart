import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../data/abacatepay_service.dart';
import '../../../shared/widgets/responsive_body.dart';

/// Tela "Apoie o app": doação por PIX via AbacatePay. A pessoa escolhe o
/// valor, o app gera o QR Code + copia-e-cola e acompanha até o pagamento.
class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

enum _Stage { pickAmount, loading, showPix, paid }

class _SupportScreenState extends State<SupportScreen> {
  static const _presets = [5, 10, 20, 50];

  final _customCtrl = TextEditingController();
  int? _selectedPreset = 10;
  _Stage _stage = _Stage.pickAmount;
  PixCharge? _charge;
  Uint8List? _qrBytes;
  Timer? _pollTimer;
  String? _error;

  @override
  void dispose() {
    _pollTimer?.cancel();
    _customCtrl.dispose();
    super.dispose();
  }

  int? get _amountCents {
    if (_selectedPreset != null) return _selectedPreset! * 100;
    final normalized = _customCtrl.text.trim().replaceAll(',', '.');
    final reais = double.tryParse(normalized);
    if (reais == null) return null;
    return (reais * 100).round();
  }

  /// Mínimo de R$ 5: abaixo disso as taxas do gateway consomem a doação.
  static const _minCents = 500;

  Future<void> _generatePix() async {
    final cents = _amountCents;
    if (cents == null || cents < _minCents) {
      setState(() => _error = 'O valor mínimo da doação é R\$ 5,00.');
      return;
    }
    setState(() {
      _stage = _Stage.loading;
      _error = null;
    });
    try {
      final charge = await AbacatePayService.instance.createPix(cents);
      if (!mounted) return;
      setState(() {
        _charge = charge;
        _qrBytes = Uint8List.fromList(charge.qrPngBytes);
        _stage = _Stage.showPix;
      });
      _startPolling();
    } on AbacatePayException catch (e) {
      if (!mounted) return;
      setState(() {
        _stage = _Stage.pickAmount;
        _error = e.message;
      });
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      final charge = _charge;
      if (charge == null) return;
      try {
        final status = await AbacatePayService.instance.checkStatus(charge.id);
        if (!mounted) return;
        if (status == 'PAID') {
          _pollTimer?.cancel();
          setState(() => _stage = _Stage.paid);
        } else if (status == 'EXPIRED' || status == 'CANCELLED') {
          _pollTimer?.cancel();
          setState(() {
            _stage = _Stage.pickAmount;
            _charge = null;
            _error = 'O PIX expirou. Gere um novo quando quiser.';
          });
        }
      } catch (_) {
        // Sem internet momentânea: continua tentando no próximo tick.
      }
    });
  }

  Future<void> _copyBrCode() async {
    final code = _charge?.brCode;
    if (code == null) return;
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Código PIX copiado! Cole no app do seu banco.'),
      backgroundColor: AppColors.surfaceCard,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Apoie o app'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: SafeArea(
        child: switch (_stage) {
          _Stage.pickAmount => _buildPickAmount(),
          _Stage.loading => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
          _Stage.showPix => _buildShowPix(),
          _Stage.paid => _buildPaid(),
        },
      ),
    );
  }

  Widget _buildPickAmount() {
    return ListView(
      padding: responsivePadding(context, horizontal: 20, top: 20, bottom: 20),
      children: [
        Container(
          width: 72,
          height: 72,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.favorite_rounded, color: AppColors.accent, size: 36),
        ),
        const SizedBox(height: 16),
        const Text(
          'Ajude a manter o app no ar',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textPrimary, fontSize: 19, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        const Text(
          'O Carteira do CAC é gratuito e feito por desenvolvedores independentes. '
          'Sua doação via PIX, de qualquer valor, paga os custos e financia as próximas funcionalidades.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5, height: 1.5),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: _presets.map((v) {
            final selected = _selectedPreset == v;
            return ChoiceChip(
              label: Text('R\$ $v'),
              selected: selected,
              onSelected: (_) => setState(() {
                _selectedPreset = v;
                _customCtrl.clear();
              }),
              selectedColor: AppColors.accent,
              backgroundColor: AppColors.surfaceCard,
              labelStyle: TextStyle(
                color: selected ? AppColors.textOnAccent : AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
              side: BorderSide(color: selected ? AppColors.accent : AppColors.border),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _customCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(
            labelText: 'Ou digite outro valor (R\$)',
            hintText: 'mínimo R\$ 5',
          ),
          onChanged: (_) => setState(() => _selectedPreset = null),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.statusUrgent, fontSize: 13)),
        ],
        const SizedBox(height: 20),
        ElevatedButton.icon(
          onPressed: _generatePix,
          icon: const Icon(Icons.qr_code_2_rounded),
          label: const Text('Gerar PIX'),
          style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 52)),
        ),
        const SizedBox(height: 12),
        const Text(
          'Pagamento processado pela AbacatePay. Nenhum dado do seu acervo é enviado.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textDisabled, fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildShowPix() {
    return ListView(
      padding: responsivePadding(context, horizontal: 20, top: 20, bottom: 20),
      children: [
        const Text(
          'Escaneie o QR Code ou use o copia-e-cola',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        if (_qrBytes != null)
          Center(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Image.memory(_qrBytes!, width: 220, height: 220, fit: BoxFit.contain),
            ),
          ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _copyBrCode,
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: const Text('Copiar código PIX'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.accent,
            side: const BorderSide(color: AppColors.accent),
            minimumSize: const Size(double.infinity, 48),
          ),
        ),
        const SizedBox(height: 20),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent),
            ),
            SizedBox(width: 10),
            Flexible(
              child: Text('Aguardando pagamento...',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'O QR Code vale por 15 minutos. Assim que o PIX cair, confirmamos aqui.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textDisabled, fontSize: 11.5),
        ),
      ],
    );
  }

  Widget _buildPaid() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.statusOk.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.favorite_rounded, color: AppColors.statusOk, size: 48),
            ),
            const SizedBox(height: 20),
            const Text(
              'Muito obrigado! 💚',
              style: TextStyle(color: AppColors.textPrimary, fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            const Text(
              'Seu apoio mantém o Carteira do CAC no ar e gratuito para toda a comunidade CAC.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.5),
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Voltar ao app'),
            ),
          ],
        ),
      ),
    );
  }
}
