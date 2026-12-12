import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/app.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/ui/auth/widgets/login_screen.dart';
import 'package:subscription_tracker/ui/auth/widgets/register_screen.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';
import 'package:subscription_tracker/ui/core/widgets/adaptive_dialog_action.dart';
import 'package:subscription_tracker/ui/core/widgets/app_shell.dart';
import 'package:subscription_tracker/ui/premium/widgets/premium_screen.dart';
import 'package:subscription_tracker/ui/settings/widgets/premium_tile.dart';
import 'package:subscription_tracker/ui/subscriptions/widgets/subscription_card.dart';
import 'package:subscription_tracker/ui/subscriptions/widgets/subscription_detail_screen.dart';
import 'package:subscription_tracker/ui/subscriptions/widgets/subscription_list_screen.dart';

import '../fakes/fake_auth_repository.dart';
import '../helpers/app_scenarios.dart';
import '../helpers/test_providers.dart';

// Tugas F.1: transisi halaman. Rute yang ditumpuk memakai `MaterialPage`
// (transisi dari tema: geser bergaya iOS di iPhone, Material di Android).
// Pengalihan otomatis (Masuk/Daftar → Beranda, Keluar → Masuk) dan
// Masuk ↔ Daftar memakai `NoTransitionPage`, jadi tidak bergeser seperti
// push. Perpindahan antartab tidak pernah beranimasi karena `IndexedStack`.
//
// Cara memeriksa: pada frame pertama layar tujuan muncul, posisinya sudah
// penuh di (0, 0). Bila ada animasi, layar masih tergeser atau mengecil.

const _session = AuthSession(
  accessToken: 'token-rahasia',
  userId: 7,
  email: 'budi@mail.com',
);

final _today = DateTime.utc(2026, 11, 17);

Finder get _emailField => find.widgetWithText(TextFormField, 'Email');
Finder get _passwordField => find.widgetWithText(TextFormField, 'Password');

Future<void> _pumpApp(
  WidgetTester tester,
  FakeAuthRepository authRepository,
) async {
  await tester.pumpWidget(
    testProviderScope(
      authRepository: authRepository,
      overrides: [todayProvider.overrideWithValue(_today)],
      child: const SubscriptionTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Frame-frame pendek (5 ms) sampai [finder] muncul, supaya pemeriksaan
/// berikutnya terjadi di awal animasi bila animasi itu ada.
Future<void> _pumpUntilShown(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 200 && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 5));
  }
  expect(finder, findsOneWidget);
}

Rect _screenRect(WidgetTester tester) =>
    Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;

/// Layar [finder] sudah menempati seluruh layar, tanpa geser atau skala.
void _expectInPlace(WidgetTester tester, Finder finder) {
  expect(tester.getRect(finder), _screenRect(tester));
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  const platforms = TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.iOS,
  });

  testWidgets('Masuk → Beranda tanpa animasi push', (tester) async {
    await _pumpApp(tester, FakeAuthRepository(loginResult: _session));
    await tester.enterText(_emailField, 'budi@mail.com');
    await tester.enterText(_passwordField, 'rahasia123');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));

    await _pumpUntilShown(tester, find.byType(AppShell));

    _expectInPlace(tester, find.byType(AppShell));
    expect(find.byType(LoginScreen), findsNothing);
  }, variant: platforms);

  // Halaman tujuan sama dengan Masuk → Beranda, tetapi jalurnya berbeda
  // (daftar lalu login otomatis dari layar Daftar).
  testWidgets('Daftar → Beranda tanpa animasi push', (tester) async {
    await _pumpApp(tester, FakeAuthRepository(loginResult: _session));
    await tester.tap(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterScreen), findsOneWidget);
    await tester.enterText(_emailField, 'budi@mail.com');
    await tester.enterText(_passwordField, 'rahasia123');
    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));

    await _pumpUntilShown(tester, find.byType(AppShell));

    _expectInPlace(tester, find.byType(AppShell));
    expect(find.byType(RegisterScreen), findsNothing);
  }, variant: platforms);

  testWidgets('Masuk → Daftar → Masuk tanpa animasi push', (tester) async {
    await _pumpApp(tester, FakeAuthRepository());

    await tester.tap(find.text('Belum punya akun? Daftar'));
    await _pumpUntilShown(tester, find.byType(RegisterScreen));
    _expectInPlace(tester, find.byType(RegisterScreen));
    expect(find.byType(LoginScreen), findsNothing);

    await tester.tap(find.text('Sudah punya akun? Masuk'));
    await _pumpUntilShown(tester, find.byType(LoginScreen));
    _expectInPlace(tester, find.byType(LoginScreen));
    expect(find.byType(RegisterScreen), findsNothing);
  }, variant: platforms);

  testWidgets('Keluar → Masuk tanpa animasi push', (tester) async {
    await _pumpApp(tester, FakeAuthRepository(storedSession: _session));
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Pengaturan'),
      ),
    );
    await tester.pumpAndSettle();
    final tile = find.widgetWithText(ListTile, 'Keluar');
    await tester.scrollUntilVisible(tile.hitTestable(), 100);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AdaptiveDialogAction, 'Keluar'));

    await _pumpUntilShown(tester, find.byType(LoginScreen));

    _expectInPlace(tester, find.byType(LoginScreen));
    expect(find.byType(AppShell), findsNothing);
  }, variant: platforms);

  // Pengaman regresi: antartab tidak pernah beranimasi (IndexedStack), apa
  // pun jenis halamannya.
  testWidgets('antartab tanpa animasi', (tester) async {
    await _pumpApp(tester, FakeAuthRepository(storedSession: _session));
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Langganan'),
      ),
    );

    await _pumpUntilShown(tester, find.byType(SubscriptionListScreen));

    expect(tester.getTopLeft(find.byType(SubscriptionListScreen)), Offset.zero);
  }, variant: platforms);

  // Pembanding positif: rute yang ditumpuk benar-benar beranimasi, jadi
  // test di atas tidak lulus hanya karena semua transisi mati (bug F.1).
  testWidgets('membuka detail langganan beranimasi', (tester) async {
    setPhoneSize(tester);
    await pumpScenario(
      tester,
      appScenarios.singleWhere((s) => s.name == 'Langganan tab Aktif'),
    );
    await tester.tap(find.byType(SubscriptionCard).first);

    await _pumpUntilShown(tester, find.byType(SubscriptionDetailScreen));

    expect(
      tester.getRect(find.byType(SubscriptionDetailScreen)),
      isNot(_screenRect(tester)),
    );
    // Frame demi frame, bukan pumpAndSettle: indikator loading di detail bisa
    // berputar terus karena repository palsu tidak mengirim ulang data.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    _expectInPlace(tester, find.byType(SubscriptionDetailScreen));
  }, variant: platforms);

  // Tugas P.2: halaman Premium di dalam tab Pengaturan memakai `_page`,
  // jadi beranimasi seperti Profil. Layarnya tidak penuh (tab bawah tetap),
  // jadi posisi awal dibandingkan dengan posisi akhirnya sendiri.
  testWidgets('membuka Premium beranimasi', (tester) async {
    setPhoneSize(tester);
    await pumpScenario(
      tester,
      appScenarios.singleWhere((s) => s.name == 'Pengaturan'),
    );
    await tester.tap(find.byKey(PremiumTile.tileKey));

    await _pumpUntilShown(tester, find.byType(PremiumScreen));
    final first = tester.getRect(find.byType(PremiumScreen));

    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final settled = tester.getRect(find.byType(PremiumScreen));
    expect(first, isNot(settled), reason: 'frame pertama belum di tempatnya');
  }, variant: platforms);
}
