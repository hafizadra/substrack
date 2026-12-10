import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/database/sync_state.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/services/subscription_sync_service.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

import '../../fakes/fake_subscription_server.dart';
import '../../helpers/test_providers.dart';

// Tugas B.3.6: SubscriptionSyncService.pause/resume. Selama Keluar dan
// penjaga ganti akun tidak ada putaran yang berjalan (architecture.md 7.4.6),
// dan putaran yang sedang berjalan berhenti setelah request saat itu.

void main() {
  late FakeSubscriptionServer server;
  late ProviderContainer container;

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    server = FakeSubscriptionServer();
    container = createTestContainer(httpAdapter: server);
  });

  tearDown(() => container.dispose());

  SubscriptionSyncService service() =>
      container.read(subscriptionSyncServiceProvider);
  AppDatabase db() => container.read(appDatabaseProvider);

  Subscription monthly(String name) => Subscription(
    name: name,
    priceIdr: 54990,
    billingPeriod: BillingPeriod.monthly,
    billingDay: 15,
    nextPaymentDate: DateTime.utc(2030, 1, 15),
    status: SubscriptionStatus.active,
    statusChangedAt: DateTime.utc(2026, 12, 1),
    createdAt: DateTime(2000),
    updatedAt: DateTime(2000),
  );

  Future<void> add(String name) =>
      container.read(subscriptionRepositoryProvider).add(monthly(name));

  Future<List<SyncState>> states() async => [
    for (final row in await db().select(db().subscriptions).get())
      row.syncState,
  ];

  test('ditahan: syncAndPull tidak mengirim request, stoppedBy paused, '
      'antrean utuh', () async {
    await add('Netflix');
    await service().pause();

    final report = await service().syncAndPull();

    expect(report.stoppedBy, SyncStop.paused);
    expect(server.requests, isEmpty);
    expect(await states(), [SyncState.pendingCreate]);
    expect(service().isPaused, isTrue);
  });

  test('resume → putaran berikutnya berjalan seperti biasa', () async {
    await add('Netflix');
    await service().pause();
    service().resume();

    final report = await service().syncAndPull();

    expect(report.stoppedBy, isNull);
    expect(server.requests, ['POST /subscriptions', 'GET /subscriptions']);
    expect(service().isPaused, isFalse);
  });

  test('putaran berjalan: pause menunggu request yang sedang dikirim, lalu '
      'berhenti tanpa request berikutnya dan tanpa pull', () async {
    await add('Netflix');
    await add('Spotify');
    final hold = server.hold('POST');

    final round = service().syncAndPull();
    await hold.reached;
    var paused = false;
    final pausing = service().pause().then((_) => paused = true);
    await pumpEventQueue();
    expect(paused, isFalse, reason: 'request pertama masih berjalan');

    hold.release();
    await pausing;
    final report = await round;

    expect(report.stoppedBy, SyncStop.paused);
    expect(server.requests, ['POST /subscriptions']);
    expect(await states(), [SyncState.synced, SyncState.pendingCreate]);
    expect(service().isRunning, isFalse);
  });

  test('ditahan setelah push selesai: pull tidak dijalankan', () async {
    await add('Netflix');
    final hold = server.hold('POST');

    final round = service().syncAndPull();
    await hold.reached;
    final pausing = service().pause();
    hold.release();
    await pausing;

    expect((await round).stoppedBy, SyncStop.paused);
    expect(server.requests, ['POST /subscriptions']);
  });

  test('bertumpuk: dua pause butuh dua resume', () async {
    await service().pause();
    await service().pause();
    service().resume();
    expect(service().isPaused, isTrue);
    expect((await service().syncAndPull()).stoppedBy, SyncStop.paused);

    service().resume();
    expect(service().isPaused, isFalse);
    service().resume(); // tidak pernah negatif
    await service().pause();
    expect(service().isPaused, isTrue);
  });
}
