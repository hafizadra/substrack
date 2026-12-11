import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:subscription_tracker/app.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/routing/app_router.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';
import 'package:subscription_tracker/ui/settings/widgets/account_card.dart';
import 'package:subscription_tracker/ui/settings/widgets/settings_screen.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../helpers/app_scenarios.dart';
import '../../helpers/test_providers.dart';

// Tugas P.1.5: kartu akun di paling atas Pengaturan (US-17 PR-1, PR-2;
// architecture.md 7.3), Android dan iOS. Elemen dicari lewat teks atau Key,
// bukan tipe widget (persiapan tahap UI iOS).
void main() {
  const platforms = TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.iOS,
  });
  const withoutName = AuthSession(
    accessToken: 'token-a',
    userId: 7,
    email: 'budi@mail.com',
  );
  const withName = AuthSession(
    accessToken: 'token-a',
    userId: 7,
    email: 'budi@mail.com',
    displayName: 'Budi Santoso',
  );
  final card = find.byKey(AccountCard.cardKey);

  Future<ProviderContainer> pumpSettings(
    WidgetTester tester, {
    AuthSession? session = withoutName,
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
    return ProviderScope.containerOf(
      tester.element(find.byType(SettingsScreen)),
    );
  }

  /// Teks di dalam kartu akun.
  Finder inCard(String text) =>
      find.descendant(of: card, matching: find.text(text));

  group('isi kartu', () {
    // PR-1, 7.3: tanpa nama → judul email, subjudul "Atur profil".
    testWidgets('tanpa nama: judul email, subjudul "Atur profil", inisial '
        'dari email', (tester) async {
      await pumpSettings(tester);

      expect(card, findsOneWidget);
      expect(inCard('budi@mail.com'), findsOneWidget);
      expect(inCard('Atur profil'), findsOneWidget);
      expect(inCard('B'), findsOneWidget);
    }, variant: platforms);

    // PR-2: nama tampil di kartu akun.
    testWidgets('dengan nama: judul nama, subjudul email, inisial dari nama', (
      tester,
    ) async {
      await pumpSettings(tester, session: withName);

      expect(inCard('Budi Santoso'), findsOneWidget);
      expect(inCard('budi@mail.com'), findsOneWidget);
      expect(inCard('Atur profil'), findsNothing);
      expect(inCard('B'), findsOneWidget);
    }, variant: platforms);

    // PR-2: setelah disimpan (profileUpdated, P.1.3) kartu langsung berubah;
    // nama dihapus → kembali ke email + "Atur profil".
    testWidgets('nama diubah lalu dihapus → kartu langsung mengikuti', (
      tester,
    ) async {
      final container = await pumpSettings(tester);
      final notifier = container.read(authSessionProvider.notifier);

      notifier.profileUpdated(withName);
      await tester.pumpAndSettle();
      expect(inCard('Budi Santoso'), findsOneWidget);
      expect(inCard('Atur profil'), findsNothing);

      notifier.profileUpdated(withName.copyWith(displayName: () => null));
      await tester.pumpAndSettle();
      expect(inCard('Budi Santoso'), findsNothing);
      expect(inCard('budi@mail.com'), findsOneWidget);
      expect(inCard('Atur profil'), findsOneWidget);
    }, variant: platforms);

    testWidgets('belum masuk → kartu tidak tampil', (tester) async {
      await pumpSettings(tester, session: null);

      expect(card, findsNothing);
      expect(find.text('Atur profil'), findsNothing);
    }, variant: platforms);

    // NFR-04: nama 50 karakter (batas PR-2) dan email panjang tetap satu
    // baris di HP sempit dengan huruf 200%.
    testWidgets('nama 50 karakter dan email panjang, lebar 360 dp, huruf '
        '200%: satu baris berelipsis, tanpa overflow', (tester) async {
      setPhoneSize(tester, widthDp: 360);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final longName = 'N' * 50;
      final longEmail = '${'pengguna.dengan.alamat.panjang' * 3}@mail.com';

      await pumpSettings(
        tester,
        session: AuthSession(
          accessToken: 'token-a',
          userId: 7,
          email: longEmail,
          displayName: longName,
        ),
      );

      expect(tester.takeException(), isNull);
      for (final text in [longName, longEmail]) {
        final widget = tester.widget<Text>(inCard(text));
        expect(widget.maxLines, 1);
        expect(widget.overflow, TextOverflow.ellipsis);
      }
    }, variant: platforms);
  });

  group('pembaca layar', () {
    // Tambahan pemilik (P.1.5): lingkaran inisial disembunyikan, kartu
    // dibacakan sebagai satu kesatuan: judul, subjudul, lalu petunjuk.
    testWidgets('satu kesatuan: nama, email, petunjuk "Membuka Profil"; '
        'inisial tidak dibacakan', (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        await pumpSettings(tester, session: withName);

        // Node gabungan (MergeSemantics) yang memuat teks kartu.
        final node = tester.getSemantics(inCard('Budi Santoso'));
        final data = node.getSemanticsData();
        expect(data.label, 'Budi Santoso\nbudi@mail.com');
        expect(data.hint, 'Membuka Profil');
        expect(data.flagsCollection.isButton, isTrue);
        expect(data.hasAction(SemanticsAction.tap), isTrue);
        // Node yang sama untuk subjudul: satu kesatuan, bukan dua node.
        expect(tester.getSemantics(inCard('budi@mail.com')), same(node));
        // Tidak ada node anak (misalnya "B" sendirian).
        var children = 0;
        node.visitChildren((_) {
          children++;
          return true;
        });
        expect(children, 0);
        expect(
          find.bySemanticsLabel(RegExp(r'^B$')),
          findsNothing,
          reason: 'inisial tidak dibacakan terpisah',
        );
      } finally {
        semantics.dispose();
      }
    }, variant: platforms);

    testWidgets('tanpa nama: email lalu "Atur profil"', (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        await pumpSettings(tester);

        final data = tester
            .getSemantics(inCard('Atur profil'))
            .getSemanticsData();
        expect(data.label, 'budi@mail.com\nAtur profil');
        expect(data.hint, 'Membuka Profil');
        expect(data.hasAction(SemanticsAction.tap), isTrue);
      } finally {
        semantics.dispose();
      }
    }, variant: platforms);
  });

  test('accountInitial: huruf kapital, cadangan email, emoji utuh', () {
    expect(accountInitial('budi', 'x@mail.com'), 'B');
    expect(accountInitial(null, 'siti@mail.com'), 'S');
    // Emoji = dua unit UTF-16; harus utuh, bukan setengah (`'😀'[0]`).
    expect(accountInitial('😀 Budi', 'x@mail.com'), '😀');
    // Emoji gabungan (keluarga, ZWJ) tetap satu karakter.
    expect(accountInitial('👨‍👩‍👧 Keluarga', 'x@mail.com'), '👨‍👩‍👧');
    expect(accountInitial('ölaf', 'x@mail.com'), 'Ö');
    expect(accountInitial('김민수', 'x@mail.com'), '김');
  });

  // PR-1: kartu adalah pintu ke Profil, dengan aplikasi dan router asli.
  testWidgets('aplikasi asli: ketuk kartu → Profil, tab bawah tetap; '
      'kembali → Pengaturan', (tester) async {
    await tester.pumpWidget(
      testProviderScope(
        authRepository: FakeAuthRepository(storedSession: withName),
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

    await tester.tap(card);
    await tester.pumpAndSettle();

    expect(find.text('Ubah password'), findsOneWidget);
    expect(
      GoRouterState.of(tester.element(find.text('Ubah password'))).uri.path,
      AppRoutes.profile,
    );
    expect(find.byType(NavigationBar), findsOneWidget);

    // Locale id_ID: tooltip tombol kembali "Kembali" (catatan P.1.4).
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah password'), findsNothing);
    expect(card, findsOneWidget);
  }, variant: platforms);
}
