import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:carteira_cac/features/support/data/support_service.dart';
import 'package:carteira_cac/features/support/data/support_store.dart';
import 'package:carteira_cac/features/support/presentation/support_entry.dart';

class _FakeStore implements SupportStore {
  // Síncrono: o que a loja envia chega na hora no serviço.
  final controller = StreamController<List<PurchaseDetails>>.broadcast(sync: true);
  bool available = true;
  bool opens = true;
  Object? buyError;
  Object? finishError;
  List<ProductDetails> catalog = [
    _product('apoio_grande', 'R\$ 21,90'),
    _product('apoio_pequeno', 'R\$ 4,90'),
    _product('apoio_medio', 'R\$ 9,90'),
  ];
  List<PurchaseDetails> pendingFinish = [];
  final bought = <String>[];
  final finished = <String?>[];
  int queries = 0;

  void send(PurchaseDetails purchase) => controller.add([purchase]);

  @override
  Stream<List<PurchaseDetails>> get purchases => controller.stream;
  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<List<ProductDetails>> products(Set<String> ids) async {
    queries++;
    return catalog;
  }

  @override
  Future<bool> buy(ProductDetails product) async {
    if (buyError != null) throw buyError!;
    bought.add(product.id);
    return opens;
  }

  @override
  Future<List<PurchaseDetails>> unfinished() async => pendingFinish;
  @override
  Future<void> finish(PurchaseDetails purchase) async {
    if (finishError != null) throw finishError!;
    finished.add(purchase.purchaseID);
    pendingFinish = [];
  }
}

ProductDetails _product(String id, String price) =>
    ProductDetails(id: id, title: id, description: '', price: price, rawPrice: 1, currencyCode: 'BRL');

PurchaseDetails _purchase(PurchaseStatus status, {String id = 'c1', String product = 'apoio_medio'}) =>
    PurchaseDetails(
      purchaseID: id,
      productID: product,
      verificationData:
          PurchaseVerificationData(localVerificationData: '', serverVerificationData: 'token-$id', source: 'teste'),
      transactionDate: null,
      status: status,
    );

void main() {
  late _FakeStore store;
  late SupportService service;
  setUp(() {
    store = _FakeStore();
    service = SupportService.forTest(store);
  });

  Future<void> buying() async {
    await service.start();
    await service.buy(service.products.first);
    expect(service.status, SupportStatus.buying);
  }

  test('ordena os produtos e ignora os que não são de apoio', () async {
    store.catalog.add(_product('outro', 'R\$ 1,00'));
    await service.start();
    expect(service.products.map((p) => p.id), SupportService.productIds);
  });

  test('sem loja, fica sem produtos e sem erro; tenta de novo depois', () async {
    store.available = false;
    await service.start();
    expect(service.products, isEmpty);
    expect(store.queries, 0);
    store.available = true;
    await service.start();
    expect(service.products, hasLength(3));
  });

  test('compra paga é concluída uma vez, mesmo entregue repetida', () async {
    await buying();
    store.send(_purchase(PurchaseStatus.purchased));
    store.send(_purchase(PurchaseStatus.purchased));
    await pumpEventQueue();
    expect(store.finished, ['c1']);
    expect(service.status, SupportStatus.thanks);

    service.clearMessage();
    store.send(_purchase(PurchaseStatus.purchased));
    await pumpEventQueue();
    expect(service.status, SupportStatus.idle, reason: 'não agradece duas vezes');
  });

  test('dá para apoiar de novo', () async {
    await buying();
    store.send(_purchase(PurchaseStatus.purchased));
    await pumpEventQueue();
    await service.buy(service.products.first);
    store.send(_purchase(PurchaseStatus.purchased, id: 'c2'));
    await pumpEventQueue();
    expect(store.finished, ['c1', 'c2']);
  });

  test('cancelada volta ao normal; erro avisa', () async {
    await buying();
    // O Google cancela sem dizer o produto.
    store.send(_purchase(PurchaseStatus.canceled, id: '', product: ''));
    expect(service.status, SupportStatus.idle);

    await service.buy(service.products.first);
    store.send(_purchase(PurchaseStatus.error, id: '', product: ''));
    expect(service.status, SupportStatus.error);
    expect(service.canBuy, isTrue);
    expect(store.finished, isEmpty);
  });

  test('loja que não abre ou falha ao abrir vira erro', () async {
    store.opens = false;
    await service.start();
    await service.buy(service.products.first);
    expect(service.status, SupportStatus.error);
    store.buyError = Exception('falhou');
    await service.buy(service.products.first);
    expect(service.status, SupportStatus.error);
  });

  test('pendente não é concluída até ser paga', () async {
    await buying();
    store.send(_purchase(PurchaseStatus.pending));
    await pumpEventQueue();
    expect(service.status, SupportStatus.pending);
    expect(store.finished, isEmpty);
    store.send(_purchase(PurchaseStatus.purchased));
    await pumpEventQueue();
    expect(service.status, SupportStatus.thanks);
  });

  test('ao reabrir o app conclui a compra interrompida, mas não a pendente', () async {
    store.pendingFinish = [
      _purchase(PurchaseStatus.pending, id: 'p'),
      _purchase(PurchaseStatus.purchased, id: 'x', product: 'outro'),
      _purchase(PurchaseStatus.purchased),
    ];
    await service.start();
    expect(store.finished, ['c1']);
    expect(service.status, SupportStatus.thanks);
  });

  test('falha ao concluir não agradece, bloqueia nova compra e tenta de novo', () async {
    await buying();
    store.finishError = Exception('sem internet');
    store.send(_purchase(PurchaseStatus.purchased));
    await pumpEventQueue();
    expect(service.status, SupportStatus.unfinished);
    expect(service.canBuy, isFalse);

    store
      ..finishError = null
      ..pendingFinish = [_purchase(PurchaseStatus.purchased)];
    await service.start();
    expect(store.finished, ['c1']);
    expect(service.status, SupportStatus.thanks);
  });

  group('telas', () {
    Future<void> pump(WidgetTester tester, {double scale = 1}) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          body: SupportEntry(
            service: service,
            builder: (_, open) => ListTile(title: const Text(SupportEntry.label), onTap: open),
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('a entrada some quando a loja não devolve produtos', (tester) async {
      store.catalog = [];
      await pump(tester);
      expect(find.text(SupportEntry.label), findsNothing);
      expect(tester.takeException(), isNull);
    });

    for (final scale in [1.0, 2.0]) {
      testWidgets('mostra o preço da loja e agradece, fonte $scale', (tester) async {
        await pump(tester, scale: scale);
        await tester.tap(find.text(SupportEntry.label));
        await tester.pumpAndSettle();
        final price = find.text('R\$ 21,90');
        await tester.scrollUntilVisible(price, 100, scrollable: find.byType(Scrollable).first);
        await tester.ensureVisible(price);
        await tester.pumpAndSettle();
        await tester.tap(price);
        await tester.pump();
        expect(store.bought, ['apoio_grande']);

        store.send(_purchase(PurchaseStatus.purchased));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, 2000));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.text('Obrigado pelo apoio!'), 100,
            scrollable: find.byType(Scrollable).first);
        expect(tester.takeException(), isNull);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(service.status, SupportStatus.idle);
      });
    }
  });
}
