import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/responsive_body.dart';
import '../../legal/presentation/terms_screen.dart';
import '../data/support_service.dart';

class SupportScreen extends StatefulWidget {
  /// Troca a loja nos testes.
  final SupportService? service;

  const SupportScreen({super.key, this.service});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  late final SupportService _service = widget.service ?? SupportService.instance;

  static const _labels = {
    'apoio_pequeno': 'Apoio pequeno',
    'apoio_medio': 'Apoio médio',
    'apoio_grande': 'Apoio grande',
  };

  static final _storeName = Platform.isIOS ? 'App Store' : 'Google Play';

  /// Com artigo: "a App Store", "o Google Play".
  static final _theStore = Platform.isIOS ? 'a App Store' : 'o Google Play';

  @override
  void initState() {
    super.initState();
    unawaited(_service.start());
  }

  @override
  void dispose() {
    // Depois do quadro: avisar quem escuta durante a desmontagem é erro.
    final service = _service;
    WidgetsBinding.instance.addPostFrameCallback((_) => service.clearMessage());
    super.dispose();
  }

  String? get _message => switch (_service.status) {
        SupportStatus.idle => null,
        SupportStatus.buying => 'Continue na tela de pagamento da loja.',
        SupportStatus.pending =>
          'A loja ainda está confirmando o pagamento. Pode fechar o app: a confirmação chega sozinha.',
        SupportStatus.unfinished =>
          'O pagamento foi feito, mas falta concluir com a loja. Verifique a internet e abra esta '
              'tela de novo. Não é preciso pagar outra vez.',
        SupportStatus.thanks => 'Obrigado pelo apoio!',
        SupportStatus.error => 'A compra não foi concluída. Se quiser, tente de novo daqui a pouco.',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Apoiar o app'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: _service,
          builder: (context, _) {
            final message = _message;
            return ListView(
              padding: responsivePadding(context, horizontal: 20, top: 24, bottom: 32),
              children: [
                const Text(
                  'O Carteira do CAC é gratuito. Se ele ajuda você, dá para apoiar com um valor '
                  'pequeno.',
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 18, height: 1.4),
                ),
                const SizedBox(height: 10),
                Text(
                  'O apoio é voluntário e não libera nenhum recurso: o app continua igual para todo '
                  'mundo. É um pagamento único, feito pela loja ($_storeName).',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 15, height: 1.45),
                ),
                const SizedBox(height: 24),
                if (message != null) ...[
                  Semantics(
                    liveRegion: true,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceCard,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        message,
                        style: const TextStyle(color: AppColors.textPrimary, fontSize: 15, height: 1.4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (_service.products.isEmpty)
                  const Text(
                    'O apoio não está disponível agora.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
                  ),
                for (final product in _service.products)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: OutlinedButton(
                      onPressed: _service.canBuy ? () => _service.buy(product) : null,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        disabledForegroundColor: AppColors.textSecondary,
                        side: const BorderSide(color: AppColors.accent),
                        minimumSize: const Size(double.infinity, 56),
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _labels[product.id] ?? product.title,
                              style: const TextStyle(fontSize: 16),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Text(
                              product.price,
                              textAlign: TextAlign.end,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  'Não recebemos os dados do seu cartão. O reembolso é pedido para $_theStore, sem '
                  'prejuízo dos seus direitos de consumidor.',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.45),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => const TermsScreen())),
                    child: const Text('Termos de Uso'),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
