import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:subscription_tracker/routing/app_router.dart';
import 'package:subscription_tracker/ui/profile/widgets/change_email_screen.dart';
import 'package:subscription_tracker/ui/profile/widgets/change_password_screen.dart';
import 'package:subscription_tracker/ui/profile/widgets/edit_display_name_screen.dart';
import 'package:subscription_tracker/ui/profile/widgets/profile_screen.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../helpers/test_providers.dart';

// Aplikasi kecil untuk test widget Profil (tugas P.1.4): rute Profil yang
// sama dengan app_router.dart, tanpa tab lain. Alur dari Pengaturan dengan
// router asli ada di profile_flow_test.dart.

/// Mengisi kolom ber-[key] (dicari lewat `Key`, bukan tipe widget, supaya
/// tetap berlaku setelah widget diganti di tahap UI iOS).
Future<void> enterField(WidgetTester tester, String key, String text) async {
  await tester.enterText(find.byKey(Key(key)), text);
  await tester.pump();
}

/// Mengetuk tombol Simpan lalu menunggu jawaban repository palsu.
Future<void> tapSave(WidgetTester tester) async {
  await tester.tap(find.text('Simpan'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Membuka Profil dengan [repository], lalu (bila diberi) layar ubah
/// [route] di atasnya, supaya `pop` kembali ke Profil.
Future<void> pumpProfile(
  WidgetTester tester,
  FakeAuthRepository repository, {
  String? route,
}) async {
  final router = GoRouter(
    initialLocation: AppRoutes.profile,
    routes: [
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfileScreen(),
        routes: [
          GoRoute(
            path: 'name',
            builder: (context, state) => const EditDisplayNameScreen(),
          ),
          GoRoute(
            path: 'email',
            builder: (context, state) => const ChangeEmailScreen(),
          ),
          GoRoute(
            path: 'password',
            builder: (context, state) => const ChangePasswordScreen(),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    testProviderScope(
      authRepository: repository,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  if (route != null) {
    await tester.tap(
      find.text(switch (route) {
        AppRoutes.profileName => 'Nama',
        AppRoutes.profileEmail => 'Email',
        _ => 'Ubah password',
      }),
    );
    await tester.pumpAndSettle();
  }
}
