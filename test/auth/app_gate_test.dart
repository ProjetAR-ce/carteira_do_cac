import 'package:carteira_cac/features/auth/data/auth_service.dart';
import 'package:carteira_cac/features/auth/presentation/app_gate.dart';
import 'package:carteira_cac/features/auth/presentation/lock_screen.dart';
import 'package:carteira_cac/features/legal/presentation/consent_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final auth = AuthService.instance;
  var now = DateTime(2026, 12, 25, 12);
  var ready = 0;

  setUp(() {
    now = DateTime(2026, 12, 25, 12);
    ready = 0;
    auth.clock = () => now;
    auth.sessionUnlocked = true;
    FlutterSecureStorage.setMockInitialValues({
      'cac_pin_hash': 'hash',
      'cac_auth_setup': 'true',
    });
  });

  Future<void> pumpApp(WidgetTester tester, {bool accepted = true}) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => AppGate(
          isAccepted: () async => accepted,
          beforeOpen: () async {
            await auth.isAuthSetup();
            throw Exception('falha simulada de plugin');
          },
          onReady: () => ready++,
          child: child!,
        ),
        home: const Scaffold(body: Center(child: TextField())),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> away(WidgetTester tester, Duration time) async {
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    now = now.add(time);
    for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('sem aceite, mostra o consentimento e não monta o app', (tester) async {
    await pumpApp(tester, accepted: false);
    expect(find.byType(ConsentScreen), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(ready, 0);
  });

  testWidgets('volta rápida não tranca', (tester) async {
    await pumpApp(tester);
    expect(ready, 1);
    await away(tester, const Duration(seconds: 20));
    expect(find.byType(LockScreen), findsNothing);
  });

  testWidgets('volta demorada tranca sem perder o texto, e o acerto libera', (tester) async {
    await pumpApp(tester);
    await tester.enterText(find.byType(TextField), 'rascunho');
    await away(tester, const Duration(seconds: 40));
    expect(find.byType(LockScreen), findsOneWidget);

    // Botão voltar não fecha a cobertura.
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(LockScreen), findsOneWidget);

    auth.authSuccesses.value++;
    await tester.pump();
    expect(find.byType(LockScreen), findsNothing);
    expect(find.text('rascunho'), findsOneWidget);
  });

  testWidgets('autenticação feita com o app em segundo plano não vira laço', (tester) async {
    await pumpApp(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    now = now.add(const Duration(minutes: 1));
    auth.debugMarkSuccess();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.byType(LockScreen), findsNothing);
  });

  testWidgets('sem proteção configurada não tranca', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    await pumpApp(tester);
    await away(tester, const Duration(hours: 1));
    expect(find.byType(LockScreen), findsNothing);
  });
}
