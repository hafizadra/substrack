import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/database/sync_state.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/repositories/subscription_repository.dart';
import 'package:subscription_tracker/data/services/subscription_sync_service.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

import '../../fakes/fake_notification_service.dart';
import '../../fakes/fake_subscription_server.dart';
import '../../helpers/test_providers.dart';

// Tugas B.3.4: dua "perangkat" = dua container dengan database in-memory
// masing-masing dan satu server palsu yang sama, masuk ke akun yang sama.
// SY-4 (tambah/ubah/hapus di A tampil di B), SY-5 (rutinitas harian di dua
// HP tanpa konflik), SY-16 (server dikosongkan).

class _Device {
  _Device(FakeSubscriptionServer server)
    : notifications = FakeNotificationService() {
    container = createTestContainer(
      httpAdapter: server,
      notifications: notifications,
    );
  }

  final FakeNotificationService notifications;
  late final ProviderContainer container;

  SubscriptionRepository get repo =>
      container.read(subscriptionRepositoryProvider);
  AppDatabase get db => container.read(appDatabaseProvider);
  SubscriptionSyncService get sync =>
      container.read(subscriptionSyncServiceProvider);

  Future<List<SubscriptionRow>> rows() => (db.select(
    db.subscriptions,
  )..orderBy([(s) => OrderingTerm.asc(s.id)])).get();

  Future<List<Subscription>> visible() => repo.watchAll().first;

  Future<SyncReport> syncNow() async {
    final report = await sync.syncAndPull();
    expect(report.stoppedBy, isNull);
    return report;
  }
}

void main() {
  late FakeSubscriptionServer server;
  late _Device a;
  late _Device b;

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    server = FakeSubscriptionServer();
    a = _Device(server);
    b = _Device(server);
  });

  tearDown(() {
    a.container.dispose();
    b.container.dispose();
  });

  Subscription monthly({String name = 'Netflix', DateTime? nextPaymentDate}) =>
      Subscription(
        name: name,
        priceIdr: 54990,
        billingPeriod: BillingPeriod.monthly,
        billingDay: 15,
        nextPaymentDate: nextPaymentDate ?? DateTime.utc(2030, 1, 15),
        status: SubscriptionStatus.active,
        statusChangedAt: DateTime.utc(2026, 12, 1),
        createdAt: DateTime(2000),
        updatedAt: DateTime(2000),
      );

  test('tambah, ubah, lalu hapus di satu perangkat tampil di perangkat lain '
      '(SY-4)', () async {
    // Tambah di A.
    await a.repo.add(monthly());
    await a.syncNow();
    final pulled = await b.syncNow();
    expect(pulled.pulled, 1);
    final inB = (await b.visible()).single;
    expect(inB.name, 'Netflix');
    final rowA = (await a.rows()).single;
    final rowB = (await b.rows()).single;
    expect(rowB.clientRef, rowA.clientRef);
    expect(rowB.remoteId, rowA.remoteId);
    expect(b.notifications.scheduled, isNotEmpty);

    // Ubah di B.
    await b.repo.update(inB.copyWith(priceIdr: 65000));
    await b.syncNow();
    await a.syncNow();
    final inA = (await a.visible()).single;
    expect(inA.priceIdr, 65000);
    expect(inA.id, rowA.id, reason: 'ID lokal A tetap');

    // Hapus di A.
    await a.repo.delete(inA.id!);
    await a.syncNow();
    final removed = await b.syncNow();
    expect(removed.removedByPull, 1);
    expect(await b.rows(), isEmpty);
    expect(b.notifications.scheduled, isEmpty);
  });

  test('rutinitas harian di kedua HP: isi sama dan tanpa pemberitahuan '
      'konflik (SY-5)', () async {
    await a.repo.add(monthly(nextPaymentDate: DateTime.utc(2031, 1, 15)));
    await a.syncNow();
    await b.syncNow();
    final notices = <SyncNotice>[];
    final subscription = b.sync.notices.listen(notices.add);
    addTearDown(subscription.cancel);

    // Kedua HP dibuka setelah tanggal tagihan lewat.
    final today = DateTime.utc(2031, 1, 20);
    for (final device in [a, b]) {
      await device.container
          .read(subscriptionMaintenanceServiceProvider)
          .run(today: today);
    }
    await a.syncNow();
    final second = await b.syncNow();

    expect(second.updatedElsewhere, 0);
    expect(notices, isEmpty);
    final rowA = (await a.rows()).single;
    final rowB = (await b.rows()).single;
    expect(rowA.nextPaymentDate, '2031-02-15');
    expect(rowB.nextPaymentDate, '2031-02-15');
    expect(rowB.syncState, SyncState.synced);
    expect(rowB.remoteVersion, rowA.remoteVersion);
  });

  test('perubahan di B yang belum terkirim tidak hilang saat A menghapus '
      'baris lain', () async {
    await a.repo.add(monthly(name: 'Netflix'));
    await a.repo.add(monthly(name: 'Spotify'));
    await a.syncNow();
    await b.syncNow();
    final spotifyA = (await a.visible()).firstWhere((s) => s.name == 'Spotify');
    await a.repo.delete(spotifyA.id!);
    await a.syncNow();
    final netflixB = (await b.visible()).firstWhere((s) => s.name == 'Netflix');
    await b.repo.update(netflixB.copyWith(priceIdr: 70000));

    await b.syncNow();

    final visibleB = await b.visible();
    expect(visibleB.single.name, 'Netflix');
    expect(visibleB.single.priceIdr, 70000);
    await a.syncNow();
    expect((await a.visible()).single.priceIdr, 70000);
  });

  test('server dikosongkan: baris tersinkron hilang di kedua HP, yang belum '
      'terkirim di B bertahan dan sampai ke A (SY-16)', () async {
    await a.repo.add(monthly(name: 'Netflix'));
    await a.syncNow();
    await b.syncNow();
    server.rows.clear();
    await b.repo.add(monthly(name: 'Belum terkirim'));

    await b.syncNow();
    await a.syncNow();

    expect((await b.visible()).single.name, 'Belum terkirim');
    expect((await a.visible()).single.name, 'Belum terkirim');
  });
}
