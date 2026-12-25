import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
// Vem junto com o in_app_purchase; é por ele que se consome a compra no Android.
// ignore: depend_on_referenced_packages
import 'package:in_app_purchase_android/billing_client_wrappers.dart' show BillingResponse;
// ignore: depend_on_referenced_packages
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

/// O que o app usa da loja do aparelho (App Store ou Google Play). Separado
/// para os testes simularem a loja.
abstract interface class SupportStore {
  Stream<List<PurchaseDetails>> get purchases;
  Future<bool> isAvailable();
  Future<List<ProductDetails>> products(Set<String> ids);

  /// Abre a tela de pagamento; o resultado chega em [purchases].
  Future<bool> buy(ProductDetails product);

  /// Compras já feitas que ficaram sem concluir.
  Future<List<PurchaseDetails>> unfinished();

  /// Conclui a compra na loja e libera o produto para ser comprado de novo.
  /// Lança erro se a loja não confirmar.
  Future<void> finish(PurchaseDetails purchase);
}

class DeviceSupportStore implements SupportStore {
  // Só cria a conexão com a loja quando alguém usa.
  late final InAppPurchase _iap = InAppPurchase.instance;

  bool get _android => defaultTargetPlatform == TargetPlatform.android;

  InAppPurchaseAndroidPlatformAddition get _play =>
      _iap.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();

  @override
  Stream<List<PurchaseDetails>> get purchases => _iap.purchaseStream;

  @override
  Future<bool> isAvailable() => _iap.isAvailable();

  @override
  Future<List<ProductDetails>> products(Set<String> ids) async =>
      (await _iap.queryProductDetails(ids)).productDetails;

  // No Android quem consome é o finish(): o consumo automático do plugin não
  // vale para compra recuperada depois que o app fechou.
  @override
  Future<bool> buy(ProductDetails product) => _iap.buyConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
        autoConsume: !_android,
      );

  // No iPhone o próprio sistema reenvia as compras não concluídas em
  // purchaseStream. restorePurchases não serve: pede a senha da conta e, no
  // Android, apresenta compra pendente como se estivesse paga.
  @override
  Future<List<PurchaseDetails>> unfinished() async =>
      _android ? (await _play.queryPastPurchases()).pastPurchases : const [];

  @override
  Future<void> finish(PurchaseDetails purchase) async {
    if (!_android) return _iap.completePurchase(purchase);
    // Consumir já confirma o recebimento; sem isso o Google devolve o dinheiro
    // em três dias.
    final result = await _play.consumePurchase(purchase);
    if (result.responseCode != BillingResponse.ok) {
      throw StateError('Consumo recusado: ${result.responseCode}');
    }
  }
}
