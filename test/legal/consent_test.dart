import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:carteira_cac/features/legal/data/consent_service.dart';
import 'package:carteira_cac/features/legal/presentation/consent_screen.dart';
import 'package:carteira_cac/features/sponsors/data/ad_metrics_preference.dart';

class _FakeConsent extends ConsentService {
  _FakeConsent({this.fails = false}) : super.forTest(() async => Directory.systemTemp);
  final bool fails;
  int accepted = 0;

  @override
  Future<void> accept() async {
    if (fails) throw const FileSystemException('disco cheio');
    accepted++;
  }
}

class _FakeMetrics extends AdMetricsPreference {
  _FakeMetrics({this.enabled = false}) : super.forTest(() async => Directory.systemTemp);
  bool enabled;
  int writes = 0;

  @override
  Future<bool> isEnabled() async => enabled;

  @override
  Future<void> setEnabled(bool value) async {
    enabled = value;
    writes++;
  }
}

void main() {
  test('contagem de anúncios começa desligada e guarda a escolha', () async {
    final dir = Directory.systemTemp.createTempSync('contagem');
    addTearDown(() => dir.deleteSync(recursive: true));
    final preference = AdMetricsPreference.forTest(() async => dir);
    expect(await preference.isEnabled(), isFalse);
    await preference.setEnabled(true);
    expect(await preference.isEnabled(), isTrue);
    await preference.setEnabled(false);
    expect(await preference.isEnabled(), isFalse);
    File('${dir.path}/${AdMetricsPreference.fileName}').writeAsStringSync('{"permitido":"true"');
    expect(await preference.isEnabled(), isFalse);
  });

  group('ConsentService', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('aceite'));
    tearDown(() => dir.deleteSync(recursive: true));

    ConsentService service([String version = '1']) =>
        ConsentService.forTest(() async => dir, version: version);
    File file() => File('${dir.path}/${ConsentService.fileName}');

    test('começa sem aceite e guarda versão e data', () async {
      expect(await service().isAccepted(), isFalse);
      await service().accept();
      expect(await service().isAccepted(), isTrue);

      final data = jsonDecode(file().readAsStringSync()) as Map;
      expect(data['versao'], '1');
      final when = DateTime.parse(data['aceito_em'] as String);
      expect(when.isUtc, isTrue);
      expect(DateTime.now().toUtc().difference(when).inMinutes, 0);
    });

    test('versão nova dos termos pede o aceite de novo', () async {
      await service('1').accept();
      expect(await service('2').isAccepted(), isFalse);
      await service('2').accept();
      expect(await service('2').isAccepted(), isTrue);
    });

    test('arquivo estragado conta como não aceito e pode ser regravado', () async {
      for (final content in ['', '{"versao":', '[]', '{"versao":"1"}']) {
        file().writeAsStringSync(content);
        expect(await service().isAccepted(), isFalse, reason: content);
      }
      await service().accept();
      expect(await service().isAccepted(), isTrue);
    });
  });

  group('ConsentScreen', () {
    late _FakeMetrics metrics;
    setUp(() => metrics = _FakeMetrics());

    Future<void> pump(WidgetTester tester, Widget screen, {Size size = const Size(360, 800), double scale = 1}) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        key: UniqueKey(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: screen,
      ));
    }

    bool enabled(WidgetTester tester) =>
        tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed != null;

    Future<void> tapCheck(WidgetTester tester, String text) async {
      await tester.scrollUntilVisible(find.textContaining(text), 100,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.textContaining(text));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining(text));
      await tester.pump();
    }

    testWidgets('só libera o botão com as duas caixas marcadas', (tester) async {
      final service = _FakeConsent();
      var called = 0;
      await pump(tester, ConsentScreen(onAccepted: () => called++, service: service, adMetrics: metrics));

      expect(enabled(tester), isFalse);
      await tapCheck(tester, 'Tenho 18 anos');
      expect(enabled(tester), isFalse);
      await tapCheck(tester, 'Li e aceito');
      expect(enabled(tester), isTrue);
      await tapCheck(tester, 'Tenho 18 anos');
      expect(enabled(tester), isFalse);
      await tapCheck(tester, 'Tenho 18 anos');

      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      expect(service.accepted, 1);
      expect(called, 1);
      expect(metrics.enabled, isFalse, reason: 'a contagem é opcional e não veio marcada');
    });

    testWidgets('contagem de anúncios é escolha separada', (tester) async {
      await pump(tester, ConsentScreen(onAccepted: () {}, service: _FakeConsent(), adMetrics: metrics));
      await tapCheck(tester, 'permitir contar');
      expect(enabled(tester), isFalse, reason: 'não substitui o aceite');
      await tapCheck(tester, 'Tenho 18 anos');
      await tapCheck(tester, 'Li e aceito');
      expect(metrics.writes, 0, reason: 'nada é gravado antes do botão');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      expect(metrics.enabled, isTrue);
    });

    testWidgets('se não conseguir gravar, avisa e não segue', (tester) async {
      var called = 0;
      await pump(tester, ConsentScreen(onAccepted: () => called++, service: _FakeConsent(fails: true), adMetrics: metrics));
      await tapCheck(tester, 'Tenho 18 anos');
      await tapCheck(tester, 'Li e aceito');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      expect(called, 0);
      expect(find.textContaining('Não foi possível gravar'), findsOneWidget);
      expect(enabled(tester), isTrue);
    });

    testWidgets('novo aceite mostra a escolha de contagem já feita', (tester) async {
      metrics = _FakeMetrics(enabled: true);
      await pump(tester, ConsentScreen(onAccepted: () {}, service: _FakeConsent(), adMetrics: metrics));
      await tapCheck(tester, 'Tenho 18 anos');
      await tapCheck(tester, 'Li e aceito');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      expect(metrics.enabled, isTrue);
    });

    testWidgets('abre os textos completos', (tester) async {
      await pump(tester, ConsentScreen(onAccepted: () {}, service: _FakeConsent(), adMetrics: metrics));
      for (final (link, title) in const [
        ('Ler os Termos de Uso', 'Termos de Uso'),
        ('Ler a Política de Privacidade', 'Política de Privacidade'),
      ]) {
        await tapCheck(tester, link);
        await tester.pumpAndSettle();
        expect(find.widgetWithText(AppBar, title), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('cabe em celular pequeno com fonte grande', (tester) async {
      await pump(tester, ConsentScreen(onAccepted: () {}, service: _FakeConsent(), adMetrics: metrics),
          size: const Size(320, 568), scale: 2);
      await tapCheck(tester, 'Li e aceito');
      expect(tester.takeException(), isNull);
    });
  });
}
