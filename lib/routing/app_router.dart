import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/models/auth_session.dart';
import '../ui/auth/view_models/auth_session_view_model.dart';
import '../ui/auth/widgets/auth_prefill.dart';
import '../ui/auth/widgets/login_screen.dart';
import '../ui/auth/widgets/register_screen.dart';
import '../ui/core/widgets/app_shell.dart';
import '../ui/core/widgets/state_views.dart';
import '../ui/dashboard/widgets/dashboard_screen.dart';
import '../ui/profile/widgets/change_email_screen.dart';
import '../ui/profile/widgets/change_password_screen.dart';
import '../ui/profile/widgets/edit_display_name_screen.dart';
import '../ui/profile/widgets/profile_screen.dart';
import '../ui/settings/widgets/settings_screen.dart';
import '../ui/subscriptions/widgets/subscription_detail_screen.dart';
import '../ui/subscriptions/widgets/subscription_form_screen.dart';
import '../ui/subscriptions/widgets/subscription_list_screen.dart';
import '../ui/subscriptions/widgets/subscription_not_found_view.dart';
import 'auth_redirect.dart';

part 'app_router.g.dart';

/// Rute aplikasi (architecture.md bagian 3).
abstract final class AppRoutes {
  static const String dashboard = '/';
  static const String subscriptions = '/subscriptions';
  static const String subscriptionNew = '/subscriptions/new';
  static String subscriptionDetail(int id) => '/subscriptions/$id';
  static String subscriptionEdit(int id) => '/subscriptions/$id/edit';
  static const String settings = '/settings';
  static const String profile = '/settings/profile';
  static const String profileName = '/settings/profile/name';
  static const String profileEmail = '/settings/profile/email';
  static const String profilePassword = '/settings/profile/password';
  static const String login = '/login';
  static const String register = '/register';
  static const String loading = '/loading';
}

/// Router aplikasi, dengan login wajib (K2, tugas B.2.7).
///
/// Router dibuat sekali (`keepAlive`). Sesi tidak di-`watch`, karena itu
/// membuat router baru dan riwayat tab hilang. Sebagai gantinya, perubahan
/// sesi menyentuh [ValueNotifier] yang dipasang sebagai `refreshListenable`,
/// sehingga router memeriksa ulang `redirect`.
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final sessionChanged = ValueNotifier<int>(0);
  // Hanya keadaan yang dibaca `authRedirect` yang memicu pemeriksaan ulang.
  // Isi sesi yang berubah tanpa mengubah keadaan itu (nama, email, atau
  // token baru dari Profil, tugas P.1.4) tidak memicunya: pemeriksaan ulang
  // yang selesai setelah `pop` memasang lagi layar yang baru ditutup.
  ref.listen(authSessionProvider, (previous, next) {
    if (previous == null || _redirectState(previous) != _redirectState(next)) {
      sessionChanged.value++;
    }
  });

  // Navigator paling luar, di atas AppShell. Rute yang ditumpuk di sini
  // menutupi NavigationBar.
  final rootNavigatorKey = GlobalKey<NavigatorState>();
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.dashboard,
    refreshListenable: sessionChanged,
    redirect: (context, state) =>
        authRedirect(ref.read(authSessionProvider), state.uri),
    routes: [
      // Di luar shell: tanpa NavigationBar. Sekejap saat aplikasi dibuka,
      // selama sesi dibaca dari Keychain/Keystore.
      GoRoute(
        path: AppRoutes.loading,
        builder: (context, state) => const Scaffold(body: LoadingView()),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) =>
            LoginScreen(prefill: _prefillFrom(state.extra)),
      ),
      // Dibuka dari tautan di layar Masuk (tugas B.2.6).
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) =>
            RegisterScreen(prefill: _prefillFrom(state.extra)),
      ),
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
                // Anak rute daftar: tombol kembali kembali ke daftar. Semuanya
                // tampil di atas tab, tanpa NavigationBar.
                routes: [
                  // `new` harus di atas `:id`, supaya "new" tidak dibaca
                  // sebagai id.
                  GoRoute(
                    path: 'new',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => const SubscriptionFormScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: rootNavigatorKey,
                    // Id bukan angka diperlakukan seperti id yang tidak ada.
                    builder: (context, state) => SubscriptionDetailScreen(
                      id: int.tryParse(state.pathParameters['id'] ?? ''),
                    ),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        parentNavigatorKey: rootNavigatorKey,
                        builder: (context, state) {
                          final id = int.tryParse(
                            state.pathParameters['id'] ?? '',
                          );
                          // `SubscriptionFormScreen(id: null)` adalah form
                          // tambah, jadi id bukan angka ditangani di sini.
                          if (id == null) {
                            return Scaffold(
                              appBar: AppBar(),
                              body: const SubscriptionNotFoundView(),
                            );
                          }
                          return SubscriptionFormScreen(id: id);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (context, state) => const SettingsScreen(),
                // Profil (US-17, tugas P.1.4, architecture.md 7.5.7). Tanpa
                // `parentNavigatorKey`: tampil di dalam tab Pengaturan, jadi
                // NavigationBar tetap terlihat dan kembali ke Pengaturan.
                routes: [
                  GoRoute(
                    path: 'profile',
                    builder: (context, state) => const ProfileScreen(),
                    routes: [
                      GoRoute(
                        path: 'name',
                        builder: (context, state) =>
                            const EditDisplayNameScreen(),
                      ),
                      GoRoute(
                        path: 'email',
                        builder: (context, state) => const ChangeEmailScreen(),
                      ),
                      GoRoute(
                        path: 'password',
                        builder: (context, state) =>
                            const ChangePasswordScreen(),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    sessionChanged.dispose();
  });
  return router;
}

/// Bagian sesi yang menentukan hasil `authRedirect`: masih dibaca dari HP
/// tanpa nilai, error, dan sudah masuk atau belum.
(bool, bool, bool) _redirectState(AsyncValue<AuthSession?> session) => (
  session.isLoading && !session.hasValue,
  session.hasError,
  session.value != null,
);

/// `extra` hanya dipakai bila memang [AuthPrefill]; isi lain diabaikan.
AuthPrefill? _prefillFrom(Object? extra) => switch (extra) {
  final AuthPrefill prefill => prefill,
  _ => null,
};
