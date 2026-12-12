import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/ui/core/widgets/adaptive_dialog_action.dart';
import 'package:subscription_tracker/ui/settings/widgets/account_card.dart';
import 'package:subscription_tracker/ui/settings/widgets/premium_tile.dart';
import 'package:subscription_tracker/ui/settings/widgets/settings_screen.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../helpers/app_scenarios.dart';
import '../../helpers/test_providers.dart';

// Tugas P.1.5: tata letak final Pengaturan (keputusan P9, T2;
// architecture.md 7.3), Android dan iOS. Layar setinggi 3000 dp supaya
// semua baris dibangun dan posisinya bisa dibandingkan.
void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  const platforms = TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.iOS,
  });
  const session = AuthSession(
    accessToken: 'token-a',
    userId: 7,
    email: 'budi@mail.com',
  );

  Future<FakeAuthRepository> pump(
    WidgetTester tester, {
    bool showDebugTools = false,
  }) async {
    setPhoneSize(tester, heightDp: 3000);
    final repository = FakeAuthRepository(storedSession: session);
    await tester.pumpWidget(
      testProviderScope(
        authRepository: repository,
        child: MaterialApp(
          theme: ThemeData(platform: defaultTargetPlatform),
          home: SettingsScreen(showDebugTools: showDebugTools),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return repository;
  }

  double top(WidgetTester tester, Finder finder) =>
      tester.getTopLeft(finder).dy;

  final signOut = find.widgetWithText(ListTile, 'Keluar');

  // P9, P.2: kartu akun → Premium → Sinkronisasi → Pengingat bawaan →
  // Keluar → (debug).
  testWidgets('urutan: kartu akun, Premium, Sinkronisasi, Pengingat bawaan, '
      'Keluar, '
      'lalu alat debug', (tester) async {
    await pump(tester, showDebugTools: true);

    final positions = [
      top(tester, find.byKey(AccountCard.cardKey)),
      top(tester, find.byKey(PremiumTile.tileKey)),
      top(tester, find.text('Sinkronisasi')),
      top(tester, find.text('Sinkronkan sekarang')),
      top(tester, find.text('Pengingat bawaan')),
      top(tester, signOut),
      top(tester, find.text('Kirim notifikasi uji')),
    ];
    for (var i = 1; i < positions.length; i++) {
      expect(
        positions[i - 1] < positions[i],
        isTrue,
        reason: 'urutan ke-$i: $positions',
      );
    }
  }, variant: platforms);

  testWidgets('di luar mode debug, Keluar adalah baris terakhir', (
    tester,
  ) async {
    await pump(tester);

    final signOutBottom = tester.getBottomLeft(signOut).dy;
    for (final text in [
      'budi@mail.com',
      'Sinkronkan sekarang',
      'Pengingat bawaan',
      'Mati',
    ]) {
      expect(
        tester.getBottomLeft(find.text(text)).dy < signOutBottom,
        isTrue,
        reason: text,
      );
    }
    expect(find.text('Kirim notifikasi uji'), findsNothing);
  }, variant: platforms);

  // K1 (P.1.4) diganti kartu akun: satu pintu ke Profil, satu Keluar.
  testWidgets('baris email sementara (K1) tidak ada lagi; Keluar tepat satu', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Akun yang sedang dipakai'), findsNothing);
    expect(find.text('budi@mail.com'), findsOneWidget);
    expect(signOut, findsOneWidget);
  }, variant: platforms);

  // T2, P.2: baris Premium tepat di antara kartu akun dan Sinkronisasi,
  // tanpa baris lain di antaranya dan tanpa label "Segera hadir".
  testWidgets('baris Premium tepat di antara kartu akun dan Sinkronisasi; '
      'tidak ada "Segera hadir"', (tester) async {
    await pump(tester);

    final premium = find.byKey(PremiumTile.tileKey);
    expect(premium, findsOneWidget);
    expect(find.text('SubsTrack Premium'), findsOneWidget);
    expect(find.textContaining('Segera hadir'), findsNothing);
    final cardBottom = tester.getBottomLeft(find.byKey(AccountCard.cardKey)).dy;
    final premiumTop = top(tester, premium);
    final premiumBottom = tester.getBottomLeft(premium).dy;
    final syncTop = top(tester, find.text('Sinkronisasi'));
    expect(premiumTop >= cardBottom, isTrue, reason: 'Premium di bawah kartu');
    expect(
      premiumTop - cardBottom,
      lessThan(32),
      reason: 'tanpa baris di antara',
    );
    expect(syncTop >= premiumBottom, isTrue, reason: 'Sinkronisasi di bawah');
    expect(
      syncTop - premiumBottom,
      lessThan(32),
      reason: 'tanpa baris di antara',
    );
  }, variant: platforms);

  // SY-10: status sinkron tetap di bawah tombol, di bagian baru.
  testWidgets('status sinkron tampil di bawah "Sinkronkan sekarang"', (
    tester,
  ) async {
    await pump(tester);

    final status = find.text('Belum pernah disinkronkan');
    expect(status, findsOneWidget);
    expect(
      top(tester, find.text('Sinkronkan sekarang')) < top(tester, status),
      isTrue,
    );
    expect(
      top(tester, status) < top(tester, find.text('Pengingat bawaan')),
      isTrue,
    );
  }, variant: platforms);

  // S7 (B.3.6): Keluar dari posisi baru tetap memakai SignOutViewModel.
  testWidgets('Keluar dari posisi baru → konfirmasi → sesi dihapus', (
    tester,
  ) async {
    final repository = await pump(tester);

    await tester.tap(signOut);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AdaptiveDialogAction, 'Keluar'));
    await tester.pumpAndSettle();

    expect(repository.logoutCount, 1);
    expect(repository.storedSession, isNull);
    expect(find.byKey(AccountCard.cardKey), findsNothing);
    expect(find.text('Sinkronisasi'), findsNothing);
    expect(signOut, findsNothing);
  }, variant: platforms);
}
