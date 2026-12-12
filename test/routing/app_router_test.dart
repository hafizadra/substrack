import 'dart:async';

import 'package:dio/dio.dart' show HttpClientAdapter;
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/app.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/repositories/local_subscription_repository.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/routing/app_router.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';
import 'package:subscription_tracker/ui/auth/widgets/login_screen.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';
import 'package:subscription_tracker/ui/core/widgets/adaptive_dialog_action.dart';
import 'package:subscription_tracker/ui/core/widgets/state_views.dart';
import 'package:subscription_tracker/ui/dashboard/widgets/dashboard_screen.dart';
import 'package:subscription_tracker/ui/subscriptions/widgets/subscription_card.dart';
import 'package:subscription_tracker/ui/subscriptions/widgets/subscription_list_screen.dart';

import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_notification_service.dart';
import '../fakes/fake_subscription_server.dart';
import '../fakes/fake_token_storage.dart';
import '../helpers/test_providers.dart';

// US-01, K2 (login wajib), tugas B.2.7: redirect router dengan aplikasi
// asli. K3 (data lokal tidak dihapus saat keluar) digantikan S7 di B.3.6:
// keluar menghapus data dari HP, masuk lagi menariknya dari server (SY-11).

final _today = DateTime.utc(2026, 11, 17);

const _session = AuthSession(
  accessToken: 'token-rahasia',
  userId: 7,
  email: 'budi@mail.com',
);

Finder get _emailField => find.widgetWithText(TextFormField, 'Email');
Finder get _passwordField => find.widgetWithText(TextFormField, 'Password');

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  FakeAuthRepository? authRepository,
  AppDatabase? database,
  HttpClientAdapter? httpAdapter,
  FakeNotificationService? notifications,
  bool autoSync = false,
  bool settle = true,
}) async {
  await tester.pumpWidget(
    testProviderScope(
      authRepository: authRepository,
      database: database,
      httpAdapter: httpAdapter,
      notifications: notifications,
      autoSync: autoSync,
      overrides: [todayProvider.overrideWithValue(_today)],
      child: const SubscriptionTrackerApp(),
    ),
  );
  if (settle) await tester.pumpAndSettle();
  return ProviderScope.containerOf(
    tester.element(find.byType(SubscriptionTrackerApp)),
  );
}

String _location(ProviderContainer container) => container
    .read(appRouterProvider)
    .routerDelegate
    .currentConfiguration
    .uri
    .toString();

Future<void> _signIn(WidgetTester tester) async {
  await tester.enterText(_emailField, 'budi@mail.com');
  await tester.enterText(_passwordField, 'rahasia123');
  await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
  await tester.pumpAndSettle();
}

Future<void> _signOut(WidgetTester tester) async {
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
  await tester.pumpAndSettle();
}

/// Pemicu otomatis berjalan di waktu palsu `testWidgets`; `pumpAndSettle`
/// berhenti begitu tidak ada frame, jadi waktu dimajukan dulu supaya putaran
/// sinkronisasi selesai.
Future<void> _letSyncRun(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('instal bersih (belum masuk) → layar Masuk tanpa '
      'NavigationBar', (tester) async {
    final container = await _pumpApp(
      tester,
      authRepository: FakeAuthRepository(),
    );

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(_location(container), AppRoutes.login);
  });

  testWidgets('bawaan helper: penyimpanan kosong lewat tokenStorage → layar '
      'Masuk', (tester) async {
    await tester.pumpWidget(
      testProviderScope(
        tokenStorage: FakeTokenStorage(),
        overrides: [todayProvider.overrideWithValue(_today)],
        child: const SubscriptionTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('sudah masuk: selama sesi dibaca tampil LoadingView, layar '
      'Masuk tidak pernah muncul, lalu Dashboard', (tester) async {
    final repository = FakeAuthRepository(storedSession: _session)
      ..restoreGate = Completer<void>();
    final container = await _pumpApp(
      tester,
      authRepository: repository,
      settle: false,
    );

    // Beberapa frame selama Keychain/Keystore "lambat".
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(LoadingView), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
      expect(find.byType(DashboardScreen), findsNothing);
    }
    expect(_location(container), startsWith(AppRoutes.loading));

    repository.restoreGate!.complete();
    await tester.pumpAndSettle();

    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(_location(container), AppRoutes.dashboard);
  });

  testWidgets('alamat yang dibuka selama sesi dibaca tidak hilang', (
    tester,
  ) async {
    final repository = FakeAuthRepository(storedSession: _session)
      ..restoreGate = Completer<void>();
    final container = await _pumpApp(
      tester,
      authRepository: repository,
      settle: false,
    );

    container.read(appRouterProvider).go(AppRoutes.subscriptions);
    await tester.pump();
    expect(find.byType(LoadingView), findsOneWidget);
    repository.restoreGate!.complete();
    await tester.pumpAndSettle();

    expect(find.byType(SubscriptionListScreen), findsOneWidget);
    expect(_location(container), AppRoutes.subscriptions);
  });

  testWidgets('sudah masuk: membuka /login atau /register → Dashboard', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    final router = container.read(appRouterProvider);

    for (final location in [AppRoutes.login, AppRoutes.register]) {
      router.go(location);
      await tester.pumpAndSettle();

      expect(find.byType(DashboardScreen), findsOneWidget, reason: location);
      expect(_location(container), AppRoutes.dashboard, reason: location);
    }
  });

  testWidgets('belum masuk: membuka rute aplikasi → layar Masuk', (
    tester,
  ) async {
    final container = await _pumpApp(
      tester,
      authRepository: FakeAuthRepository(),
    );

    container.read(appRouterProvider).go('/subscriptions/1/edit');
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(_location(container), AppRoutes.login);
  });

  testWidgets('keluar → layar Masuk; objek router tetap sama', (tester) async {
    final repository = FakeAuthRepository(
      storedSession: _session,
      loginResult: _session,
    );
    final container = await _pumpApp(tester, authRepository: repository);
    final router = container.read(appRouterProvider);

    await _signOut(tester);

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(container.read(authSessionProvider).value, isNull);
    expect(repository.storedSession, isNull);
    expect(container.read(appRouterProvider), same(router));

    await _signIn(tester);

    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(container.read(appRouterProvider), same(router));
  });

  // K2 + S7 (B.3.6, SY-11, menggantikan K3): pengguna tahap 1 yang belum
  // pernah masuk.
  testWidgets('pengguna lama dengan data di HP: layar Masuk dulu; setelah '
      'masuk data tampil dan terunggah; keluar menghapus data dan pengingat '
      'dari HP; masuk lagi data ditarik dari server', (tester) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);
    await tester.runAsync(
      () => LocalSubscriptionRepository(db).add(
        Subscription(
          name: 'Spotify',
          priceIdr: 54990,
          billingPeriod: BillingPeriod.monthly,
          billingDay: 20,
          nextPaymentDate: DateTime.utc(2026, 11, 20),
          status: SubscriptionStatus.active,
          statusChangedAt: _today,
          createdAt: DateTime(2026, 11, 17),
          updatedAt: DateTime(2026, 11, 17),
        ),
      ),
    );
    final server = FakeSubscriptionServer();
    final notifications = FakeNotificationService();
    final repository = FakeAuthRepository(loginResult: _session);
    final container = await _pumpApp(
      tester,
      authRepository: repository,
      database: db,
      httpAdapter: server,
      notifications: notifications,
      autoSync: true,
    );

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Spotify'), findsNothing);

    // Masuk → putaran pertama mengunggah data tahap 1 (7.4.5).
    await _signIn(tester);
    await _letSyncRun(tester);
    expect(find.byType(DashboardScreen), findsOneWidget);

    Future<void> expectSpotifyListed() async {
      container.read(appRouterProvider).go(AppRoutes.subscriptions);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(SubscriptionCard, 'Spotify'), findsOneWidget);
    }

    await expectSpotifyListed();
    expect(server.rows.values.map((row) => row['name']), ['Spotify']);
    // Pengingat yang masih terjadwal di HP. Tanggal data uji sudah lewat
    // menurut jam asli, jadi diisi langsung untuk membuktikan cancelAll.
    notifications.scheduled[1] = (
      id: 1,
      date: DateTime(2027, 1, 17, 9),
      title: 'Tagihan Spotify 3 hari lagi',
      body: 'Rp54.990',
    );

    // Keluar: antrean kosong → data dan pengingat hilang dari HP, server
    // tetap menyimpan.
    await _signOut(tester);
    expect(find.byType(LoginScreen), findsOneWidget);
    final rows = await tester.runAsync(() => db.select(db.subscriptions).get());
    expect(rows, isEmpty);
    expect(notifications.scheduled, isEmpty);
    expect(server.rows.values.map((row) => row['name']), ['Spotify']);

    // Masuk lagi → Spotify ditarik dari server, tanpa POST baru.
    final postsBefore = server.requests
        .where((r) => r.startsWith('POST'))
        .length;
    await _signIn(tester);
    await _letSyncRun(tester);
    await expectSpotifyListed();
    expect(
      server.requests.where((r) => r.startsWith('POST')),
      hasLength(postsBefore),
    );
    final pulled = await tester.runAsync(
      () => db.select(db.subscriptions).get(),
    );
    expect(pulled!.single.remoteId, server.rows.keys.single);
  });

  // US-01 AC1–AC3: alur akun utuh dalam satu aplikasi (tugas B.2.9).
  testWidgets('alur US-01 utuh: daftar → Dashboard → keluar → email ganda '
      'ditolak → password salah tetap di Masuk → masuk', (tester) async {
    final repository = FakeAuthRepository(loginResult: _session);
    final container = await _pumpApp(tester, authRepository: repository);
    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.tap(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();
    expect(_location(container), AppRoutes.register);

    // AC1: password kurang dari 8 karakter ditolak tanpa request.
    await tester.enterText(_emailField, 'budi@mail.com');
    await tester.enterText(_passwordField, 'rahasia');
    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pumpAndSettle();
    expect(
      find.text('Password minimal 8 dan maksimal 64 karakter'),
      findsOneWidget,
    );
    expect(repository.registerCalls, isEmpty);

    // Daftar berhasil → login otomatis → Dashboard.
    await tester.enterText(_passwordField, 'rahasia123');
    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pumpAndSettle();
    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(container.read(authSessionProvider).value, _session);

    await _signOut(tester);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(container.read(authSessionProvider).value, isNull);

    // AC2: email yang sama didaftarkan lagi → "Email sudah digunakan".
    repository.registerError = const EmailTaken();
    await tester.tap(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();
    await tester.enterText(_emailField, 'budi@mail.com');
    await tester.enterText(_passwordField, 'rahasia123');
    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: _emailField,
        matching: find.text('Email sudah digunakan'),
      ),
      findsOneWidget,
    );
    expect(_location(container), AppRoutes.register);
    expect(container.read(authSessionProvider).value, isNull);

    // AC3: password salah → pesan, tetap di layar Masuk.
    await tester.tap(find.text('Sudah punya akun? Masuk'));
    await tester.pumpAndSettle();
    repository.loginError = const InvalidCredentials();
    await tester.enterText(_passwordField, 'salah12345');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Email atau password salah'), findsOneWidget);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(_location(container), AppRoutes.login);
    expect(container.read(authSessionProvider).value, isNull);

    // Password benar → Dashboard.
    repository.loginError = null;
    await _signIn(tester);
    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(container.read(authSessionProvider).value, _session);
  });
}
