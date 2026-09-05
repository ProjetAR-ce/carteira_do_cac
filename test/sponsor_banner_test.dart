import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:carteira_cac/features/sponsors/presentation/sponsor_banner.dart';

/// O painel de apoio divide a largura em três quadrados (Clube, Loja e
/// Despachante). Sem patrocinador, cada um mostra a mensagem do que o
/// usuário vai encontrar ali — e é justamente aí que o texto pode estourar
/// o quadrado em celular pequeno ou com fonte grande do sistema.
void main() {
  for (final size in const [Size(320, 640), Size(360, 800), Size(412, 915)]) {
    testWidgets('mostra os 3 espaços sem estourar em ${size.width.toInt()}px', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const ProviderScope(
        child: MaterialApp(home: Scaffold(body: SponsorBanner())),
      ));
      await tester.pump();

      expect(find.text('Clubes de Tiro'), findsOneWidget);
      expect(find.text('Lojas'), findsOneWidget);
      expect(find.text('Despachantes'), findsOneWidget);
      expect(find.text('Aqui você encontra informações sobre'), findsNWidgets(3));
    });
  }

  testWidgets('não estoura com a fonte do sistema aumentada', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ProviderScope(
      child: MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(1.6)),
          child: Scaffold(body: SponsorBanner()),
        ),
      ),
    ));
    await tester.pump();

    expect(find.text('Despachantes'), findsOneWidget);
  });
}
