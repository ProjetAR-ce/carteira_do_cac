import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'support_store.dart';

enum SupportStatus {
  idle,

  /// A tela de pagamento da loja está aberta.
  buying,

  /// Compra feita, falta a loja confirmar o pagamento ou uma aprovação.
  pending,

  /// Paga, mas a conclusão falhou (em geral, sem internet). O app tenta de
  /// novo sozinho.
  unfinished,
  thanks,
  error,
}

/// Apoio voluntário, comprado na loja do aparelho.
///
/// Não há validação em servidor nosso, de propósito: a compra não libera nada
/// no app, então não existe o que fraudar. Se um dia liberar algum recurso,
/// será preciso validar a compra num servidor.
class SupportService extends ChangeNotifier {
  static final SupportService instance = SupportService.forTest(DeviceSupportStore());

  @visibleForTesting
  SupportService.forTest(this._store);

  final SupportStore _store;

  /// Produtos cadastrados nas lojas, do menor para o maior. Preço e moeda vêm
  /// sempre da loja.
  static const productIds = ['apoio_pequeno', 'apoio_medio', 'apoio_grande'];

  static const _timeout = Duration(seconds: 20);

  StreamSubscription<List<PurchaseDetails>>? _subscription;
  Future<void>? _loading;

  /// Compras em conclusão ou já concluídas nesta execução: a loja pode
  /// entregar a mesma mais de uma vez.
  final Set<String> _handled = {};

  List<ProductDetails> _products = const [];
  List<ProductDetails> get products => _products;

  SupportStatus _status = SupportStatus.idle;
  SupportStatus get status => _status;

  bool get canBuy => _status != SupportStatus.buying && _status != SupportStatus.unfinished;

  /// Começa a ouvir a loja, conclui compra interrompida e busca os produtos.
  /// Pode ser chamado várias vezes; nunca lança erro.
  Future<void> start() => _loading ??= _start().whenComplete(() => _loading = null);

  Future<void> _start() async {
    try {
      // Uma assinatura só, para o app inteiro: compra pendente pode ser
      // confirmada horas depois, em qualquer tela.
      _subscription ??= _store.purchases.listen(
        (purchases) => purchases.forEach(_onPurchase),
        onError: (Object e) => _failBuying(e),
      );
      if (!await _store.isAvailable().timeout(_timeout)) return;
      await _recover();
      if (_products.isEmpty) {
        final found = await _store.products(productIds.toSet()).timeout(_timeout);
        _products = [
          for (final id in productIds) ...found.where((p) => p.id == id).take(1),
        ];
        if (_products.isNotEmpty) notifyListeners();
      }
    } catch (e) {
      // Sem loja, sem internet ou sem produto cadastrado: o apoio só não
      // aparece.
      debugPrint('Apoio indisponível: $e');
    }
  }

  Future<void> buy(ProductDetails product) async {
    if (!canBuy) return;
    _setStatus(SupportStatus.buying);
    try {
      // `false` = a loja nem abriu a tela de pagamento.
      if (!await _store.buy(product)) _failBuying('a loja não abriu a compra');
    } catch (e) {
      _failBuying(e);
    }
  }

  /// A tela de apoio fechou: esquece o aviso anterior.
  void clearMessage() {
    if (_status != SupportStatus.unfinished) _setStatus(SupportStatus.idle);
  }

  void _onPurchase(PurchaseDetails purchase) {
    switch (purchase.status) {
      case PurchaseStatus.canceled:
        if (_status == SupportStatus.buying) _setStatus(SupportStatus.idle);
      case PurchaseStatus.error:
        _failBuying(purchase.error ?? 'erro da loja');
      case PurchaseStatus.pending:
        if (productIds.contains(purchase.productID)) _setStatus(SupportStatus.pending);
      case PurchaseStatus.purchased:
      case PurchaseStatus.restored:
        // O Google pode avisar "comprado" sem dizer o quê; sem produto não há
        // o que concluir.
        if (productIds.contains(purchase.productID)) unawaited(_finish(purchase));
    }
  }

  Future<void> _finish(PurchaseDetails purchase) async {
    final id = purchase.purchaseID;
    final key = id != null && id.isNotEmpty ? id : purchase.verificationData.serverVerificationData;
    if (!_handled.add(key)) return;
    try {
      await _store.finish(purchase).timeout(_timeout);
      // Só agradece depois de concluir: assim a compra que voltar numa próxima
      // abertura não agradece duas vezes.
      _setStatus(SupportStatus.thanks);
    } catch (e) {
      debugPrint('Apoio pago, mas não concluído: $e');
      _handled.remove(key);
      _setStatus(SupportStatus.unfinished);
    }
  }

  Future<void> _recover() async {
    final purchases = await _store.unfinished().timeout(_timeout);
    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.pending) continue;
      if (!productIds.contains(purchase.productID)) continue;
      await _finish(purchase);
    }
  }

  void _failBuying(Object error) {
    debugPrint('Apoio não concluído: $error');
    if (_status == SupportStatus.buying) _setStatus(SupportStatus.error);
    // "Você já tem este item": sobrou uma compra anterior sem concluir.
    unawaited(_recover().catchError((Object e) => debugPrint('Apoio: $e')));
  }

  void _setStatus(SupportStatus status) {
    if (_status == status) return;
    _status = status;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
