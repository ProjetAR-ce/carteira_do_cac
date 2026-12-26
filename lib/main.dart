import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'core/notifications/notification_service.dart';
import 'features/auth/data/auth_service.dart';
import 'features/auth/presentation/app_gate.dart';
import 'features/backup/data/backup_service.dart';
import 'features/support/data/support_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Nada daqui pode segurar ou impedir o primeiro quadro.
  unawaited(
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]).catchError((_) {}),
  );

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const ProviderScope(child: CarteiraCacApp()));
}

/// Roda antes de qualquer tela (e antes de alguém abrir o banco).
Future<void> _beforeOpen() async {
  final dbPath = p.join(await getDatabasesPath(), 'carteira_cac.db');
  await AuthService.instance.discardLeftoversOnFreshInstall(
    hasDatabase: await databaseExists(dbPath),
  );
  // Uma restauração interrompida não pode deixar anexos soltos no aparelho.
  await BackupService.instance.cleanTemporaryFiles();
}

/// Alertas de vencimento: em paralelo, sem travar a abertura. Reagendar a
/// cada abertura recupera alertas perdidos em atualização, troca de celular
/// ou restauração de backup.
Future<void> _startNotifications() async {
  try {
    await NotificationService.instance.init();
    await NotificationService.instance.rescheduleAll();
  } catch (e) {
    debugPrint('Falha ao preparar os alertas: $e');
  }
}

class CarteiraCacApp extends ConsumerWidget {
  const CarteiraCacApp({super.key});

  static const _ptBr = Locale('pt', 'BR');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'Carteira do CAC',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      locale: _ptBr,
      supportedLocales: const [_ptBr],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: router,
      builder: (context, child) => AppGate(
        beforeOpen: _beforeOpen,
        onReady: () {
          unawaited(_startNotifications());
          // Conclui apoios que ficaram pendentes na loja.
          unawaited(SupportService.instance.start());
        },
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
