import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'core/notifications/notification_service.dart';
import 'core/widget/widget_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  await NotificationService.instance.init();

  runApp(const ProviderScope(child: CarteiraCacApp()));

  // Mantém o widget da tela inicial atualizado desde a abertura. Precisa
  // rodar depois do primeiro frame: antes disso os plugins (home_widget,
  // sqflite) ainda não estão registrados no engine.
  WidgetsBinding.instance.addPostFrameCallback((_) => WidgetService.sync());
}

class CarteiraCacApp extends ConsumerWidget {
  const CarteiraCacApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'Carteira CAC',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      routerConfig: router,
    );
  }
}
