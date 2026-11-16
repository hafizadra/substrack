import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../ui/core/widgets/app_shell.dart';
import '../ui/dashboard/widgets/dashboard_screen.dart';
import '../ui/settings/widgets/settings_screen.dart';
import '../ui/subscriptions/widgets/subscription_list_screen.dart';

part 'app_router.g.dart';

/// Rute aplikasi (architecture.md bagian 3).
abstract final class AppRoutes {
  static const String dashboard = '/';
  static const String subscriptions = '/subscriptions';
  static const String settings = '/settings';
}

/// Router aplikasi. Dibuat lewat provider supaya tahap 2 bisa menambah
/// redirect login yang membaca provider auth.
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.dashboard,
    routes: [
      // Tiap branch = satu tab dengan riwayat navigasinya sendiri.
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.dashboard,
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.subscriptions,
                builder: (context, state) => const SubscriptionListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
}
