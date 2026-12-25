import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/lock_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';

/// O aceite dos termos e o bloqueio ao voltar do segundo plano ficam no
/// AppGate (main.dart), por fora destas rotas.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/lock',
    debugLogDiagnostics: false,
    routes: [
      GoRoute(
        path: '/lock',
        name: 'lock',
        builder: (context, state) => const LockScreen(),
      ),
      GoRoute(
        path: '/dashboard',
        name: 'dashboard',
        builder: (context, state) => const DashboardScreen(),
      ),
    ],
  );
});
