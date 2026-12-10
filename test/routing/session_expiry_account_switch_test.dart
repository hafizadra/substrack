import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/app.dart';
import 'package:subscription_tracker/data/database/sync_state.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/services/sync_prefs.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';
import 'package:subscription_tracker/ui/auth/view_models/guarded_sign_in.dart';
import 'package:subscription_tracker/ui/auth/widgets/login_screen.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';
import 'package:subscription_tracker/ui/core/widgets/adaptive_dialog_action.dart';
import 'package:subscription_tracker/ui/dashboard/widgets/dashboard_screen.dart';

import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_notification_service.dart';
import '../fakes/fake_subscription_server.dart';
import '../helpers/test_providers.dart';

// Tugas B.3.6 dengan aplikasi utuh (router, pemicu otomatis, interceptor):
// sesi berakhir (401) tidak menghapus apa pun (SY-13); yang masuk berikutnya
// akun yang sama → perubahan terkirim; akun lain → penjaga ganti akun di
// layar Masuk sebelum putaran pertama (SY-14).

const _otherAccount = AuthSession(
  accessToken: 'token-test',
  userId: 2,
  email: 'lain@test.com',
);

Finder get _emailField => find.widgetWithText(TextFormField, 'Email');
Finder get _passwordField => find.widgetWithText(TextFormField, 'Password');

/// Waktu nyata diselipkan di antara pump: putaran sinkronisasi, Drift, dan
/// shared_preferences tidak selesai hanya dengan waktu palsu. [settle]
/// `false` selama tombol Masuk masih menampilkan loading.
Future<void> _letRun(WidgetTester tester, {bool settle = true}) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  if (settle) await tester.pumpAndSettle();
}

void main() {
  late FakeSubscriptionServer server;
  late FakeNotificationService notifications;
  late FakeAuthRepository auth;

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  /// Masuk sebagai [testSession] (userId 1, pemilik data), lalu satu
  /// perubahan dibuat saat server mati, lalu server menjawab 401.
  Future<ProviderContainer> expireWithPendingChange(
    WidgetTester tester, {
    required AuthSession nextLogin,
  }) async {
    server = FakeSubscriptionServer();
    notifications = FakeNotificationService();
    auth = FakeAuthRepository(
      storedSession: testSession,
      loginResult: nextLogin,
    );
    await tester.pumpWidget(
      testProviderScope(
        authRepository: auth,
        httpAdapter: server,
        notifications: notifications,
        autoSync: true,
        sharedPreferences: {SyncPrefs.lastUserIdKey: testSession.userId},
        overrides: [
          todayProvider.overrideWithValue(DateTime.utc(2026, 12, 10)),
        ],
        child: const SubscriptionTrackerApp(),
      ),
    );
    await _letRun(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SubscriptionTrackerApp)),
    );
    expect(find.byType(DashboardScreen), findsOneWidget);

    server.offline = true;
    await tester.runAsync(
      () => container
          .read(subscriptionRepositoryProvider)
          .add(
            Subscription(
              name: 'Spotify',
              priceIdr: 54990,
              billingPeriod: BillingPeriod.monthly,
              billingDay: 15,
              nextPaymentDate: DateTime.utc(2030, 1, 15),
              status: SubscriptionStatus.active,
              statusChangedAt: DateTime.utc(2026, 12, 1),
              createdAt: DateTime(2000),
              updatedAt: DateTime(2000),
            ),
          ),
    );
    // Debounce 2 detik: putaran gagal karena server mati.
    await tester.pump(const Duration(seconds: 3));
    await _letRun(tester);

    server
      ..offline = false
      ..unauthorized = true;
    await tester.runAsync(() => container.read(syncTriggerProvider).syncNow());
    await _letRun(tester);
    server.unauthorized = false;

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text(const SessionExpired().message), findsOneWidget);
    return container;
  }

  Future<List<SyncState>> states(
    WidgetTester tester,
    ProviderContainer c,
  ) async {
    final db = c.read(appDatabaseProvider);
    final rows = await tester.runAsync(() => db.select(db.subscriptions).get());
    return [for (final row in rows!) row.syncState];
  }

  Future<void> submitLogin(WidgetTester tester) async {
    await tester.enterText(_emailField, 'budi@mail.com');
    await tester.enterText(_passwordField, 'rahasia123');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await _letRun(tester, settle: false);
  }

  testWidgets('SY-13: 401 menyimpan data, antrean, dan pengingat; masuk lagi '
      'dengan akun yang sama → tanpa dialog, perubahan terkirim', (
    tester,
  ) async {
    final c = await expireWithPendingChange(tester, nextLogin: testSession);

    expect(await states(tester, c), [SyncState.pendingCreate]);
    expect(notifications.scheduled, hasLength(1));
    expect(server.rows, isEmpty);

    await submitLogin(tester);
    await _letRun(tester);

    expect(find.text('Masuk dengan akun lain?'), findsNothing);
    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(server.rows.values.map((r) => r['name']), ['Spotify']);
    expect(await states(tester, c), [SyncState.synced]);
  });

  testWidgets('SY-14: setelah 401 akun lain masuk → dialog di layar Masuk; '
      'Batal → data utuh; "Hapus dan masuk" → data lama tidak pernah '
      'terunggah ke akun baru', (tester) async {
    final c = await expireWithPendingChange(tester, nextLogin: _otherAccount);
    final postsBefore = server.requests.where((r) => r.startsWith('POST'));
    expect(server.rows, isEmpty);

    await submitLogin(tester);
    expect(find.text('Masuk dengan akun lain?'), findsOneWidget);
    await tester.tap(find.widgetWithText(AdaptiveDialogAction, 'Batal'));
    await _letRun(tester);

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text(switchCancelledMessage), findsOneWidget);
    expect(c.read(authSessionProvider).value, isNull);
    expect(await states(tester, c), [SyncState.pendingCreate]);
    expect(notifications.scheduled, hasLength(1));

    await submitLogin(tester);
    await tester.tap(
      find.widgetWithText(AdaptiveDialogAction, 'Hapus dan masuk'),
    );
    await _letRun(tester);

    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(c.read(authSessionProvider).value, _otherAccount);
    expect(await states(tester, c), isEmpty);
    expect(notifications.scheduled, isEmpty);
    expect(server.rows, isEmpty);
    expect(
      server.requests.where((r) => r.startsWith('POST')),
      hasLength(postsBefore.length),
    );
    expect(await tester.runAsync(SyncPrefs().lastUserId), 2);
  });
}
