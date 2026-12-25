import 'package:carteira_cac/features/backup/data/backup_status_service.dart';
import 'package:carteira_cac/features/backup/presentation/backup_password_dialog.dart';
import 'package:carteira_cac/features/backup/presentation/backup_screen.dart';
import 'package:carteira_cac/features/backup/presentation/providers/backup_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> open(WidgetTester tester, BackupStatus status) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [backupStatusProvider.overrideWith((ref) async => status)],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: const BackupScreen(),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('mostra a situação e o passo a passo cabe em tela pequena', (tester) async {
    await open(tester, const BackupStatus(hasData: true, hasChangesSinceBackup: true));
    expect(find.text('Último backup: nunca'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Vou trocar de celular'), 200);
    await tester.ensureVisible(find.text('Vou trocar de celular'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vou trocar de celular'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No celular antigo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('senha nova exige 8 caracteres e repetição igual', (tester) async {
    String? result;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await askBackupPassword(context, isNew: true),
          child: const Text('abrir'),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'curta');
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Use pelo menos 8 caracteres'), findsOneWidget);
    expect(find.text('As senhas não são iguais'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'comprida1');
    await tester.enterText(find.byType(TextFormField).last, 'comprida1');
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(result, 'comprida1');
  });
}
