import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/app.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/routing/app_router.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../helpers/test_providers.dart';
import 'profile_test_app.dart';

// Tugas P.1.4: alur Profil dengan aplikasi dan router asli (US-17 PR-1,
// PR-2; keputusan K1), Android dan iOS. Pintu masuk sementara: baris email
// di bagian Akun Pengaturan (tata letak final di P.1.5).
void main() {
  const platforms = TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.iOS,
  });
  const session = AuthSession(
    accessToken: 'token-a',
    userId: 7,
    email: 'budi@mail.com',
  );

  /// Rute layar yang menampilkan [text]. Rute yang dibuka dengan `push`
  /// tidak mengubah `currentConfiguration.uri`, jadi dibaca dari
  /// `GoRouterState` layar itu sendiri.
  String routeOf(WidgetTester tester, String text) =>
      GoRouterState.of(tester.element(find.text(text).first)).uri.toString();

  testWidgets('Pengaturan → ketuk kartu akun → Profil → ubah nama → '
      'SnackBar di Profil; tab bawah tetap terlihat; kembali ke Pengaturan', (
    tester,
  ) async {
    final repository = FakeAuthRepository(storedSession: session);
    await tester.pumpWidget(
      testProviderScope(
        authRepository: repository,
        overrides: [
          todayProvider.overrideWithValue(DateTime.utc(2026, 12, 11)),
        ],
        child: const SubscriptionTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Pengaturan'),
      ),
    );
    await tester.pumpAndSettle();

    final emailRow = find.text('budi@mail.com');
    await tester.scrollUntilVisible(emailRow, 100);
    await tester.tap(emailRow);
    await tester.pumpAndSettle();

    expect(routeOf(tester, 'Belum diisi'), AppRoutes.profile);
    expect(find.text('Belum diisi'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('Nama'));
    await tester.pumpAndSettle();
    expect(routeOf(tester, 'Simpan'), AppRoutes.profileName);
    expect(find.byType(NavigationBar), findsOneWidget);

    await enterField(tester, 'displayNameField', 'Budi');
    await tapSave(tester);
    await tester.pumpAndSettle();

    expect(routeOf(tester, 'Ubah password'), AppRoutes.profile);
    expect(find.text('Nama disimpan.'), findsOneWidget);
    expect(find.text('Budi'), findsOneWidget);

    // Aplikasi asli memakai locale id_ID: tooltip tombol kembali "Kembali"
    // (`pageBack()` hanya mengenal "Back").
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah password'), findsNothing);
    expect(routeOf(tester, 'budi@mail.com'), AppRoutes.settings);
  }, variant: platforms);
}
