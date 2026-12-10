import 'dart:async';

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

// Tugas B.3.7: alur sinkron utuh dengan dua "perangkat" (dua container,
// masing-masing dengan database in-memory dan pengingat palsu sendiri) dan
// satu server palsu, di akun yang sama. Melengkapi
// subscription_sync_two_devices_test (B.3.4: SY-4, SY-5, SY-16) dengan kasus
// yang sebelumnya hanya diuji dengan "perangkat lain" tiruan di server:
// SY-1 + SY-4, SY-6, SY-7, SY-3, SY-8.

class _Device {
  _Device(FakeSubscriptionServer server)
    : notifications = FakeNotificationService() {
    container = createTestContainer(
      httpAdapter: server,
      notifications: notifications,
    );
    _noticeSubscription = sync.notices.listen(notices.add);
  }

  late final StreamSubscription<SyncNotice> _noticeSubscription;

  Future<void> dispose() async {
    await _noticeSubscription.cancel();
    container.dispose();
  }

  final FakeNotificationService notifications;
  late final ProviderContainer container;

  /// Semua pemberitahuan "… dari perangkat lain" di perangkat ini.
  final notices = <SyncNotice>[];

  SubscriptionRepository get repo =>
      container.read(subscriptionRepositoryProvider);
  AppDatabase get db => container.read(appDatabaseProvider);
  SubscriptionSyncService get sync =>
      container.read(subscriptionSyncServiceProvider);

  Future<List<SubscriptionRow>> rows() => (db.select(
    db.subscriptions,
  )..orderBy([(s) => OrderingTerm.asc(s.id)])).get();

  Future<List<Subscription>> visible() => repo.watchAll().first;

  Future<Subscription> named(String name) async =>
      (await visible()).singleWhere((s) => s.name == name);

  /// Judul semua pengingat terjadwal, untuk memeriksa langganan mana yang
  /// punya pengingat.
  Iterable<String> get reminderTitles =>
      notifications.scheduled.values.map((r) => r.title);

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

  tearDown(() async {
    await a.dispose();
    await b.dispose();
  });

  Subscription monthly(String name, {int price = 54990}) => Subscription(
    name: name,
    priceIdr: price,
    billingPeriod: BillingPeriod.monthly,
    billingDay: 15,
    nextPaymentDate: DateTime.utc(2030, 1, 15),
    status: SubscriptionStatus.active,
    statusChangedAt: DateTime.utc(2026, 12, 1),
    createdAt: DateTime(2000),
    updatedAt: DateTime(2000),
  );

  /// Kedua HP berisi [names] yang sudah tersinkron.
  Future<void> syncedOnBoth(List<String> names) async {
    for (final name in names) {
      await a.repo.add(monthly(name));
    }
    await a.syncNow();
    await b.syncNow();
    expect((await b.visible()).map((s) => s.name), unorderedEquals(names));
  }

  test('SY-1 + SY-4: perubahan saat offline di A tersimpan tanpa error, lalu '
      'sampai ke B beserta pengingatnya', () async {
    await syncedOnBoth(['Netflix', 'Spotify']);

    // A offline: tambah, ubah, hapus tetap berhasil di HP (SY-1).
    server.offline = true;
    await a.repo.add(monthly('iCloud', price: 15000));
    final netflix = await a.named('Netflix');
    await a.repo.update(netflix.copyWith(priceIdr: 65000));
    await a.repo.delete((await a.named('Spotify')).id!);
    final offline = await a.sync.syncAndPull();
    expect(offline.stoppedBy, SyncStop.unreachable);
    expect(
      (await a.rows()).map((r) => r.syncState),
      containsAll([
        SyncState.pendingCreate,
        SyncState.pendingUpdate,
        SyncState.pendingDelete,
      ]),
    );
    expect(server.rows, hasLength(2), reason: 'server belum berubah');

    // Online lagi: A mengirim, B menarik (SY-4).
    server.offline = false;
    await a.syncNow();
    expect(
      (await a.rows()).map((r) => r.syncState),
      everyElement(SyncState.synced),
    );
    final pulled = await b.syncNow();

    expect(pulled.pulled, greaterThan(0));
    expect(pulled.removedByPull, 1);
    final inB = {for (final s in await b.visible()) s.name: s.priceIdr};
    expect(inB, {'Netflix': 65000, 'iCloud': 15000});
    expect(b.reminderTitles.any((t) => t.contains('iCloud')), isTrue);
    expect(b.reminderTitles.any((t) => t.contains('Spotify')), isFalse);
    expect(b.notices, isEmpty);
  });

  test('SY-6: diubah berbeda di dua HP → isi server (A) dipakai di B, dengan '
      'pemberitahuan', () async {
    await syncedOnBoth(['Netflix']);
    await a.repo.update((await a.named('Netflix')).copyWith(priceIdr: 60000));
    await b.repo.update((await b.named('Netflix')).copyWith(priceIdr: 70000));

    await a.syncNow();
    final report = await b.syncNow();

    expect(report.updatedElsewhere, 1);
    expect(b.notices.map((n) => n.message), [
      'Netflix diperbarui dari perangkat lain.',
    ]);
    expect((await b.named('Netflix')).priceIdr, 60000);
    expect((await b.rows()).single.syncState, SyncState.synced);
    expect(
      b.notifications.scheduled.values.single.body,
      contains('Rp60.000'),
      reason: 'pengingat B ikut isi server',
    );
    await a.syncNow();
    expect((await a.named('Netflix')).priceIdr, 60000);
    expect(a.notices, isEmpty);
  });

  test('SY-7: dihapus di A saat diubah di B → B ikut menghapus beserta '
      'pengingatnya, dengan pemberitahuan', () async {
    await syncedOnBoth(['Netflix', 'Spotify']);
    await a.repo.delete((await a.named('Spotify')).id!);
    await b.repo.update((await b.named('Spotify')).copyWith(priceIdr: 70000));

    await a.syncNow();
    await b.syncNow();

    expect(b.notices.map((n) => n.message), [
      'Spotify sudah dihapus di perangkat lain.',
    ]);
    expect((await b.visible()).map((s) => s.name), ['Netflix']);
    expect(b.reminderTitles.any((t) => t.contains('Spotify')), isFalse);
    expect(b.reminderTitles.any((t) => t.contains('Netflix')), isTrue);
    expect(server.rows, hasLength(1));
  });

  test('SY-3: jawaban POST di A hilang lalu dikirim ulang → satu langganan '
      'di server dan di B', () async {
    await a.repo.add(monthly('Netflix'));
    server.swallowResponseOf.add('POST');
    final lost = await a.sync.syncAndPull();
    expect(lost.stoppedBy, isNotNull);
    expect(server.rows, hasLength(1), reason: 'server sudah menyimpan');

    await a.syncNow();
    await b.syncNow();

    expect(server.rows, hasLength(1));
    expect((await a.visible()).single.name, 'Netflix');
    expect((await b.visible()).single.name, 'Netflix');
    expect((await b.rows()).single.remoteId, (await a.rows()).single.remoteId);
  });

  test('SY-8: satu langganan ditolak server di A → yang lain tetap sampai '
      'ke B; yang ditolak tidak dikirim lagi sampai diubah', () async {
    await a.repo.add(monthly('Netflix'));
    // Tahunan tanpa bulan tagihan: ditolak aturan server (400).
    await a.repo.add(
      monthly(
        'Tahunan rusak',
      ).copyWith(billingPeriod: BillingPeriod.yearly, billingMonth: () => null),
    );

    final first = await a.syncNow();
    expect(first.failed, 1);
    await b.syncNow();
    expect((await b.visible()).map((s) => s.name), ['Netflix']);
    final failed = (await a.rows()).singleWhere(
      (r) => r.name == 'Tahunan rusak',
    );
    expect(failed.syncState, SyncState.failed);

    server.requests.clear();
    await a.syncNow();
    expect(server.requests, [
      'GET /subscriptions',
    ], reason: 'tidak dikirim lagi');

    // Diubah menjadi valid → terkirim dan sampai ke B.
    await a.repo.update(
      (await a.named('Tahunan rusak')).copyWith(billingMonth: () => 3),
    );
    await a.syncNow();
    await b.syncNow();
    expect(
      (await b.visible()).map((s) => s.name),
      unorderedEquals(['Netflix', 'Tahunan rusak']),
    );
  });
}
