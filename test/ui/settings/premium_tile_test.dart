import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:subscription_tracker/app.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/routing/app_router.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';
import 'package:subscription_tracker/ui/core/widgets/adaptive_dialog_action.dart';
import 'package:subscription_tracker/ui/premium/widgets/premium_screen.dart';
import 'package:subscription_tracker/ui/settings/widgets/premium_tile.dart';
import 'package:subscription_tracker/ui/settings/widgets/settings_screen.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../helpers/test_providers.dart';

// Tugas P.2: baris "SubsTrack Premium" di Pengaturan (requirements.md
// bagian 6, architecture.md 7.3), Android dan iOS. Urutan dan jaraknya
// terhadap kartu akun dan Sinkronisasi diuji di settings_layout_test.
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
  final tile = find.byKey(PremiumTile.tileKey);

  Future<void> pumpSettings(
    WidgetTester tester, {
    AuthSession? session = session,
  }) async {
    await tester.pumpWidget(
      testProviderScope(
        authRepository: FakeAuthRepository(storedSession: session),
        child: MaterialApp(
          theme: ThemeData(platform: defaultTargetPlatform),
          home: const SettingsScreen(showDebugTools: false),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Aplikasi asli (router, tab bawah) dibuka di tab Pengaturan.
  Future<void> pumpAppAtSettings(WidgetTester tester) async {
    await tester.pumpWidget(
      testProviderScope(
        authRepository: FakeAuthRepository(storedSession: session),
        overrides: [
          todayProvider.overrideWithValue(DateTime.utc(2026, 12, 12)),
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
  }

  testWidgets('judul "SubsTrack Premium", subjudul "Multi-perangkat, ekspor, '
      'analisis", tanpa "Segera hadir"', (tester) async {
    await pumpSettings(tester);

    expect(tile, findsOneWidget);
    for (final text in [
      'SubsTrack Premium',
      'Multi-perangkat, ekspor, analisis',
    ]) {
      expect(
        find.descendant(of: tile, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
    expect(find.textContaining('Segera hadir'), findsNothing);
  }, variant: platforms);

  testWidgets('belum masuk → baris Premium tidak tampil', (tester) async {
    await pumpSettings(tester, session: null);

    expect(tile, findsNothing);
    expect(find.text('SubsTrack Premium'), findsNothing);
  }, variant: platforms);

  // Pembaca layar: satu node tombol dengan petunjuk; ikon tidak dibacakan.
  testWidgets('pembaca layar: satu kesatuan dengan petunjuk "Membuka halaman '
      'Premium"', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      await pumpSettings(tester);

      final node = tester.getSemantics(
        find.descendant(of: tile, matching: find.text('SubsTrack Premium')),
      );
      final data = node.getSemanticsData();
      expect(
        data.label,
        'SubsTrack Premium\nMulti-perangkat, ekspor, analisis',
      );
      expect(data.hint, 'Membuka halaman Premium');
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      var children = 0;
      node.visitChildren((_) {
        children++;
        return true;
      });
      expect(children, 0, reason: 'ikon tidak menjadi node sendiri');
    } finally {
      semantics.dispose();
    }
  }, variant: platforms);

  testWidgets('aplikasi asli: ketuk baris → halaman Premium, tab bawah tetap; '
      'kembali → Pengaturan', (tester) async {
    await pumpAppAtSettings(tester);

    await tester.tap(tile);
    await tester.pumpAndSettle();

    expect(find.byType(PremiumScreen), findsOneWidget);
    expect(
      GoRouterState.of(tester.element(find.byType(PremiumScreen))).uri.path,
      AppRoutes.premium,
    );
    expect(find.byType(NavigationBar), findsOneWidget);

    // Locale id_ID: tooltip tombol kembali "Kembali".
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.byType(PremiumScreen), findsNothing);
    expect(tile, findsOneWidget);
  }, variant: platforms);

  // Permintaan pemilik (P.2): baris Premium mendorong Keluar ke bawah. Di
  // layar pendek (600 dp), setelah digulir ke bawah, Keluar harus berada
  // sepenuhnya di atas tab bawah dan bisa diketuk.
  testWidgets('layar 600 dp: setelah digulir, Keluar di atas tab bawah dan '
      'bisa diketuk (dialog dibuka lalu Batal)', (tester) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(393 * 3, 600 * 3);
    addTearDown(tester.view.reset);
    await pumpAppAtSettings(tester);

    final signOut = find.widgetWithText(ListTile, 'Keluar');
    // Gulir sampai baris Keluar utuh di dalam area daftar. Di test, alat
    // debug ikut tampil di bawah Keluar, jadi tidak digulir sampai mentok.
    await tester.scrollUntilVisible(signOut.hitTestable(), 100);
    // Sejajarkan ke tepi bawah area daftar (alignment 1.0), posisi paling
    // rawan tertutup tab bawah, seperti saat baris terakhir digulir mentok.
    unawaited(
      Scrollable.ensureVisible(tester.element(signOut), alignment: 1.0),
    );
    await tester.pumpAndSettle();

    final navTop = tester.getTopLeft(find.byType(NavigationBar)).dy;
    expect(
      tester.getBottomLeft(signOut).dy,
      lessThanOrEqualTo(navTop),
      reason: 'baris Keluar tidak tertutup tab bawah',
    );
    expect(signOut.hitTestable(), findsOneWidget);

    await tester.tap(signOut);
    await tester.pumpAndSettle();
    expect(find.text('Keluar dari akun?'), findsOneWidget);
    await tester.tap(find.widgetWithText(AdaptiveDialogAction, 'Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Keluar dari akun?'), findsNothing);
    expect(signOut, findsOneWidget);

    // Di build release Keluar adalah baris terakhir. Digulir sampai mentok,
    // baris terakhir daftar (di test: "Cek server") juga harus utuh di atas
    // tab bawah, jadi ujung daftar tidak pernah tertutup.
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    final lastRow = find.ancestor(
      of: find.text('Cek server'),
      matching: find.byType(ListTile),
    );
    expect(
      tester.getBottomLeft(lastRow).dy,
      lessThanOrEqualTo(navTop),
      reason: 'ujung daftar tidak tertutup tab bawah',
    );
  }, variant: platforms);
}
