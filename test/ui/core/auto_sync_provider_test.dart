import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';
import 'package:subscription_tracker/ui/core/auto_sync_provider.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../fakes/fake_subscription_server.dart';
import '../../fakes/fake_token_storage.dart';
import '../../helpers/test_providers.dart';

// Tugas B.3.5: pemicu saat dibuka (setelah rutinitas harian), setelah masuk,
// dan pembatalan debounce saat keluar (architecture.md 7.4.3). Batas waktu
// debounce dan resume diuji dengan waktu palsu di sync_trigger_test.dart.

void main() {
  late FakeSubscriptionServer server;

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  setUp(() => server = FakeSubscriptionServer());

  /// Tagihan 15 Des yang sudah lewat pada [today] 20 Des: rutinitas harian
  /// memajukannya ke 15 Jan 2027 (BR-03).
  Subscription overdue() => Subscription(
    name: 'Netflix',
    priceIdr: 54990,
    billingPeriod: BillingPeriod.monthly,
    billingDay: 15,
    nextPaymentDate: DateTime.utc(2026, 12, 15),
    status: SubscriptionStatus.active,
    statusChangedAt: DateTime.utc(2026, 12, 1),
    createdAt: DateTime(2000),
    updatedAt: DateTime(2000),
  );

  ProviderContainer container({
    FakeTokenStorage? tokens,
    FakeAuthRepository? auth,
    bool autoSync = true,
  }) {
    final created = createTestContainer(
      httpAdapter: server,
      tokenStorage: tokens ?? FakeTokenStorage(testSession),
      authRepository: auth ?? FakeAuthRepository(storedSession: testSession),
      autoSync: autoSync,
      overrides: [todayProvider.overrideWithValue(DateTime.utc(2026, 12, 20))],
    );
    addTearDown(created.dispose);
    return created;
  }

  Future<void> settle() async {
    for (var i = 0; i < 20; i++) {
      await pumpEventQueue();
    }
  }

  test('saat dibuka dan sudah masuk: sinkron setelah rutinitas harian, jadi '
      'hasil rutinitas ikut terkirim', () async {
    final c = container();
    await c.read(subscriptionRepositoryProvider).add(overdue());

    c.read(autoSyncProvider);
    await settle();

    expect(server.requests, ['POST /subscriptions', 'GET /subscriptions']);
    expect(server.rows.values.single['nextPaymentDate'], '2027-01-15');
  });

  test(
    'belum masuk: tidak ada request; setelah masuk langsung sinkron',
    () async {
      final tokens = FakeTokenStorage();
      final c = container(tokens: tokens, auth: FakeAuthRepository());
      await c.read(subscriptionRepositoryProvider).add(overdue());

      c.read(autoSyncProvider);
      await settle();
      expect(server.requests, isEmpty);

      // Yang dilakukan LoginViewModel/RegisterViewModel setelah berhasil.
      await tokens.write(testSession);
      c.read(authSessionProvider.notifier).signedIn(testSession);
      await settle();

      expect(server.requests, ['POST /subscriptions', 'GET /subscriptions']);
    },
  );

  test('keluar membatalkan sinkronisasi yang menunggu debounce', () async {
    final c = container();
    c.read(autoSyncProvider);
    await settle();
    final trigger = c.read(syncTriggerProvider);

    await c.read(subscriptionRepositoryProvider).add(overdue());
    expect(trigger.hasPendingRequest, isTrue, reason: 'debounce 2 detik');

    await c.read(authSessionProvider.notifier).signOut();
    await settle();

    expect(trigger.hasPendingRequest, isFalse);
  });

  test('resume tepat setelah sinkron saat dibuka dilewati (sekali per '
      'menit)', () async {
    final c = container();
    c.read(autoSyncProvider);
    await settle();
    final before = List.of(server.requests);

    await c.read(autoSyncProvider.notifier).resumed();
    await settle();

    expect(server.requests, before);
  });

  test('pemicu otomatis dimatikan (bawaan helper): tidak ada request saat '
      'dibuka, setelah perubahan, dan saat resume', () async {
    final c = container(autoSync: false);
    await c.read(subscriptionRepositoryProvider).add(overdue());

    c.read(autoSyncProvider);
    await c.read(autoSyncProvider.notifier).resumed();
    await settle();

    expect(server.requests, isEmpty);
    expect(c.read(syncTriggerProvider).hasPendingRequest, isFalse);
  });
}
