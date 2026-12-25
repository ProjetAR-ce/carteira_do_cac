import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:carteira_cac/features/sponsors/data/sponsor_service.dart';
import 'package:carteira_cac/features/sponsors/presentation/providers/sponsor_provider.dart';
import 'package:carteira_cac/features/sponsors/presentation/sponsor_banner.dart';

class _FakeSponsors extends SponsorsNotifier {
  _FakeSponsors(List<Sponsor> sponsors) {
    state = sponsors;
  }
}

Sponsor _ad(String id, SponsorCategory category) => Sponsor(
      id: id,
      name: 'Anunciante $id',
      link: Uri.parse('https://exemplo.com/r/$id'),
      imagePath: 'nao-existe-$id.png',
      category: category,
    );

void main() {
  late List<String> impressions;
  setUp(() => impressions = []);

  Future<void> pump(
    WidgetTester tester,
    List<Sponsor> sponsors, {
    Size size = const Size(360, 800),
    double scale = 1,
    double top = 0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [sponsorsProvider.overrideWith((_) => _FakeSponsors(sponsors))],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(children: [
              SizedBox(height: top),
              SponsorBanner(onImpression: impressions.add),
              const SizedBox(height: 1000),
            ]),
          ),
        ),
      ),
    ));
    await tester.pump();
  }

  final club = _ad('c1', SponsorCategory.clube);
  final club2 = _ad('c2', SponsorCategory.clube);
  final agent = _ad('d1', SponsorCategory.despachante);
  final options = find.byTooltip('Opções do anúncio');

  testWidgets('sem anunciante o painel não ocupa a tela', (tester) async {
    await pump(tester, const []);
    expect(find.text('Publicidade'), findsNothing);
    expect(tester.getSize(find.byType(SponsorBanner)).height, 0);
  });

  testWidgets('mostra só o espaço que tem anunciante', (tester) async {
    await pump(tester, [agent]);
    expect(find.text('Publicidade'), findsOneWidget);
    expect(options, findsOneWidget);
  });

  for (final (size, scale) in const [
    (Size(320, 640), 1.0),
    (Size(320, 640), 2.0),
    (Size(412, 915), 1.0),
    (Size(1000, 700), 1.0),
  ]) {
    testWidgets('dois espaços em ${size.width.toInt()}px, fonte $scale', (tester) async {
      await pump(tester, [club, agent], size: size, scale: scale);
      expect(options, findsNWidgets(2));
      await tester.longPress(find.bySemanticsLabel('Publicidade: Anunciante c1'));
      await tester.pumpAndSettle();
      expect(find.text('Denunciar anúncio'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('conta uma impressão por anúncio, mesmo com o rodízio dando voltas', (tester) async {
    await pump(tester, [club, club2, agent]);
    expect(impressions, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    expect(impressions, isEmpty, reason: 'ainda não ficou um segundo na tela');
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(impressions..sort(), ['c1', 'c2', 'd1']);
  });

  testWidgets('fora da área visível não conta; ao rolar até ele, conta', (tester) async {
    await pump(tester, [club], top: 900);
    await tester.pump(const Duration(seconds: 5));
    expect(impressions, isEmpty);
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -500));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(impressions, ['c1']);
  });

  testWidgets('com outra tela por cima não conta', (tester) async {
    await pump(tester, [club]);
    await tester.tap(options);
    await tester.pumpAndSettle();
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(impressions, isEmpty);
  });

  test('sem permissão de contagem o clique leva m=0', () {
    final link = Uri.parse('https://exemplo.com/r/1');
    expect(SponsorService.clickUri(link, metricsEnabled: true), link);
    expect(SponsorService.clickUri(link, metricsEnabled: false).toString(), 'https://exemplo.com/r/1?m=0');
    final other = Uri.parse('https://exemplo.com/pagina');
    expect(SponsorService.clickUri(other, metricsEnabled: false), other);
  });

  group('lista do servidor', () {
    Map<String, dynamic> ad(String id, Object? category, [Map<String, dynamic> extra = const {}]) => {
          'id': id,
          'name': id,
          'category': category,
          'image': 'https://exemplo.com/$id.png',
          'link': 'https://exemplo.com/r/$id',
          'active': true,
          ...extra,
        };
    List<SponsorEntry> parse(List<Object?> ads) =>
        SponsorService.parseList(jsonEncode({'sponsors': ads}));

    test('ignora loja, categoria desconhecida ou ausente', () {
      final result = parse([
        ad('a', 'clube'),
        ad('b', 'loja'),
        ad('c', 'Lojas'),
        ad('d', 'arsenal'),
        ad('e', null),
        ad('f', 'Despachantes'),
      ]);
      expect(result.map((e) => e.id), ['a', 'f']);
    });

    test('ignora pausado, repetido, id perigoso e imagem sem https', () {
      final result = parse([
        ad('a', 'clube'),
        ad('a', 'clube'),
        ad('b', 'clube', {'active': false}),
        ad('../../fora', 'clube'),
        ad('c', 'clube', {'image': 'http://exemplo.com/c.png'}),
        'lixo',
      ]);
      expect(result.map((e) => e.id), ['a']);
    });

    test('só aceita link https', () {
      for (final link in ['http://x.com', 'javascript:alert(1)', 'intent://x', 'https:///x', '', null]) {
        expect(SponsorService.safeLink(link), isNull, reason: '$link');
      }
      expect(SponsorService.safeLink('https://x.com/r/1').toString(), 'https://x.com/r/1');
      expect(parse([ad('a', 'clube', {'link': 'http://x.com'})]).single.link, isNull);
    });

    test('reconhece PNG, JPEG e WebP pelo conteúdo', () {
      expect(SponsorService.isImage([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0]), isTrue);
      expect(SponsorService.isImage([0xFF, 0xD8, 0xFF, 0xE0]), isTrue);
      expect(SponsorService.isImage(ascii.encode('RIFF0000WEBPVP8 ')), isTrue);
      expect(SponsorService.isImage(ascii.encode('<html></html>')), isFalse);
      expect(SponsorService.isImage(const []), isFalse);
    });
  });
}
