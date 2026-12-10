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

import '../../fakes/fake_subscription_server.dart';
import '../../helpers/test_providers.dart';

// Tugas B.3.3, risiko R7: pengguna mengubah atau menghapus langganan saat
// request untuk baris itu sedang berjalan. Request ditahan di server palsu
// (FakeSubscriptionServer.hold), lalu pengguna bertindak, lalu request
// dilanjutkan. Perubahan pengguna tidak boleh hilang dan baris tidak boleh
// menjadi synced (architecture.md 7.4.3).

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

  SubscriptionRepository repo() =>
      container.read(subscriptionRepositoryProvider);
  AppDatabase db() => container.read(appDatabaseProvider);
  SubscriptionSyncService service() =>
      container.read(subscriptionSyncServiceProvider);

  Future<SubscriptionRow?> rowOf(int id) => (db().select(
    db().subscriptions,
  )..where((s) => s.id.equals(id))).getSingleOrNull();

  Future<SubscriptionRow> row(int id) async {
    final found = await rowOf(id);
    if (found == null) fail('Baris $id tidak ada');
    return found;
  }

  Subscription monthly({String name = 'Netflix'}) => Subscription(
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

  Future<void> editPrice(int id, int price) async {
    final current = await repo().getById(id);
    await repo().update(current!.copyWith(priceIdr: price));
  }

  Future<({int id, int remoteId})> addSynced() async {
    final added = await repo().add(monthly());
    await service().sync();
    final synced = await row(added.id!);
    expect(synced.syncState, SyncState.synced);
    return (id: added.id!, remoteId: synced.remoteId!);
  }

  test('diubah selama POST: isi pengguna tetap, pendingUpdate dengan '
      'remoteId, lalu terkirim di putaran berikutnya (SY-9)', () async {
    final added = await repo().add(monthly());
    final hold = server.hold('POST');

    final running = service().sync();
    await hold.reached;
    await editPrice(added.id!, 65000);
    hold.release();
    await running;

    final after = await row(added.id!);
    expect(after.syncState, SyncState.pendingUpdate);
    expect(after.priceIdr, 65000);
    expect(after.remoteId, 1);
    expect(after.remoteVersion, 0);

    await service().sync();

    expect(server.rows[1]!['priceIdr'], 65000);
    expect((await row(added.id!)).syncState, SyncState.synced);
  });

  test('dihapus selama POST yang sampai: tombstone mendapat remoteId lalu '
      'langsung DELETE (catatan B.3.1)', () async {
    final added = await repo().add(monthly());
    final hold = server.hold('POST');

    final running = service().sync();
    await hold.reached;
    await repo().delete(added.id!);
    expect((await row(added.id!)).syncState, SyncState.pendingDelete);
    hold.release();
    final report = await running;

    expect(report.stoppedBy, isNull);
    expect(server.requests, ['POST /subscriptions', 'DELETE /subscriptions/1']);
    expect(server.rows, isEmpty);
    expect(await rowOf(added.id!), isNull);
  });

  test('dihapus selama POST yang ternyata tidak terkirim: tombstone '
      'langsung dihapus, tanpa request lagi', () async {
    final added = await repo().add(monthly());
    final hold = server.hold('POST');

    final running = service().sync();
    await hold.reached;
    await repo().delete(added.id!);
    server.offline = true;
    hold.release();
    await running;

    expect(await rowOf(added.id!), isNull);
    server.offline = false;
    await service().sync();
    expect(server.requests, ['POST /subscriptions']);
  });

  test('diubah selama PUT: version baru disimpan, isi pengguna dikirim di '
      'putaran berikutnya', () async {
    final synced = await addSynced();
    await editPrice(synced.id, 60000);
    final hold = server.hold('PUT');

    final running = service().sync();
    await hold.reached;
    await editPrice(synced.id, 65000);
    hold.release();
    await running;

    final after = await row(synced.id);
    expect(after.syncState, SyncState.pendingUpdate);
    expect(after.priceIdr, 65000);
    expect(after.remoteVersion, 1);

    await service().sync();

    expect(server.rows[synced.remoteId]!['priceIdr'], 65000);
    expect(server.rows[synced.remoteId]!['version'], 2);
    expect((await row(synced.id)).syncState, SyncState.synced);
  });

  test('diubah selama penyelesaian 409 isi beda: perubahan pengguna menang, '
      'tanpa pemberitahuan (keputusan B.3.3)', () async {
    final synced = await addSynced();
    server.editOnServer(synced.remoteId, {'priceIdr': 65000});
    await editPrice(synced.id, 70000);
    final notices = <SyncNotice>[];
    service().notices.listen(notices.add);
    final hold = server.hold('GET');

    final running = service().sync();
    await hold.reached;
    await editPrice(synced.id, 80000);
    hold.release();
    final report = await running;
    await pumpEventQueue();

    expect(report.updatedElsewhere, 0);
    expect(notices, isEmpty);
    final after = await row(synced.id);
    expect(after.priceIdr, 80000);
    expect(after.syncState, SyncState.pendingUpdate);
    expect(after.remoteVersion, 1);

    await service().sync();

    expect(server.rows[synced.remoteId]!['priceIdr'], 80000);
    expect((await row(synced.id)).syncState, SyncState.synced);
  });

  test('diubah selama penyelesaian 409 isi sama: version diambil, baris '
      'tetap pendingUpdate', () async {
    final synced = await addSynced();
    server.touchOnServer(synced.remoteId);
    await editPrice(synced.id, 54990);
    final hold = server.hold('GET');

    final running = service().sync();
    await hold.reached;
    await editPrice(synced.id, 65000);
    hold.release();
    await running;

    final after = await row(synced.id);
    expect(after.syncState, SyncState.pendingUpdate);
    expect(after.priceIdr, 65000);
    expect(after.remoteVersion, 1);
  });

  group('satu putaran pada satu waktu', () {
    test('pemicu selama putaran: Future yang sama, diulang sekali', () async {
      await repo().add(monthly());
      final hold = server.hold('POST');

      final first = service().sync();
      await hold.reached;
      final second = service().sync();
      final third = service().sync();
      expect(identical(first, second), isTrue);
      expect(identical(first, third), isTrue);
      expect(service().isRunning, isTrue);
      // Perubahan baru selama putaran: dikirim oleh ulangan.
      await repo().add(monthly(name: 'Spotify'));
      hold.release();
      final report = await first;

      expect(report.pushed, 2);
      expect(server.requests, ['POST /subscriptions', 'POST /subscriptions']);
      expect(service().isRunning, isFalse);

      // Setelah selesai, sync() memulai putaran baru.
      final again = service().sync();
      expect(identical(again, first), isFalse);
      await again;
    });

    test('401 membatalkan ulangan', () async {
      await repo().add(monthly());
      final hold = server.hold('POST');

      final first = service().sync();
      await hold.reached;
      service().sync();
      server.unauthorized = true;
      hold.release();
      final report = await first;

      expect(report.stoppedBy, SyncStop.sessionExpired);
      expect(server.requests, hasLength(1));
    });
  });
}
