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

// Tugas B.3.4, risiko R7 dan SY-9: pengguna menyimpan, menghapus, atau
// menambah saat daftar server sedang ditarik. GET ditahan di server palsu
// (gate), pengguna bertindak, lalu GET dilanjutkan. Perubahan pengguna tidak
// boleh tertimpa, dan terkirim di putaran berikutnya (architecture.md
// 7.4.3).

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

  Future<({int id, int remoteId})> addSynced({String name = 'Netflix'}) async {
    final added = await repo().add(monthly(name: name));
    await service().syncAndPull();
    final row = (await rowOf(added.id!))!;
    expect(row.syncState, SyncState.synced);
    return (id: added.id!, remoteId: row.remoteId!);
  }

  Future<void> editPrice(int id, int price) async {
    final current = await repo().getById(id);
    await repo().update(current!.copyWith(priceIdr: price));
  }

  /// Menjalankan [syncAndPull] dengan GET daftar ditahan, menjalankan
  /// [duringPull] selama ditahan, lalu melanjutkannya.
  Future<SyncReport> pullWhile(Future<void> Function() duringPull) async {
    final hold = server.hold('GET');
    final running = service().syncAndPull();
    await hold.reached;
    await duringPull();
    hold.release();
    return running;
  }

  test('ubah saat GET berjalan: tidak tertimpa walaupun server beda, lalu '
      'terkirim di putaran berikutnya (SY-9)', () async {
    final synced = await addSynced();
    final other = await addSynced(name: 'Spotify');
    server.editOnServer(other.remoteId, {'priceIdr': 12345});

    await pullWhile(() => editPrice(synced.id, 70000));

    final row = (await rowOf(synced.id))!;
    expect(row.priceIdr, 70000);
    expect(row.syncState, SyncState.pendingUpdate);
    // Baris lain di daftar yang sama tetap digabung.
    expect((await rowOf(other.id))!.priceIdr, 12345);

    final next = await service().syncAndPull();
    expect(next.pushed, 1);
    expect(server.rows[synced.remoteId]!['priceIdr'], 70000);
    expect((await rowOf(synced.id))!.syncState, SyncState.synced);
  });

  test('ubah saat GET berjalan dan server berisi perubahan perangkat lain '
      'untuk baris itu: pull tidak menimpa, lalu SY-6 berlaku di putaran '
      'berikutnya (isi server menang dengan pemberitahuan)', () async {
    final synced = await addSynced();
    final notices = <SyncNotice>[];
    final subscription = service().notices.listen(notices.add);
    addTearDown(subscription.cancel);

    await pullWhile(() async {
      server.editOnServer(synced.remoteId, {'priceIdr': 65000});
      await editPrice(synced.id, 70000);
    });

    expect((await rowOf(synced.id))!.priceIdr, 70000);

    final next = await service().syncAndPull();
    expect(next.updatedElsewhere, 1);
    expect((await rowOf(synced.id))!.priceIdr, 65000);
    expect(notices.single, isA<SyncUpdatedElsewhere>());
  });

  test('hapus saat GET berjalan: tidak dihidupkan lagi, DELETE di putaran '
      'berikutnya', () async {
    final synced = await addSynced();

    await pullWhile(() => repo().delete(synced.id));

    expect((await rowOf(synced.id))!.syncState, SyncState.pendingDelete);
    expect(await repo().getById(synced.id), isNull);

    await service().syncAndPull();
    expect(await rowOf(synced.id), isNull);
    expect(server.rows, isEmpty);
  });

  test('tambah saat GET berjalan: tidak dihapus walaupun tidak ada di '
      'daftar server, POST di putaran berikutnya', () async {
    await addSynced();
    late int addedId;

    await pullWhile(() async {
      addedId = (await repo().add(monthly(name: 'Baru'))).id!;
    });

    expect((await rowOf(addedId))!.syncState, SyncState.pendingCreate);

    await service().syncAndPull();
    expect((await rowOf(addedId))!.syncState, SyncState.synced);
    expect(server.rows, hasLength(2));
  });

  test(
    'dihapus di server dan diubah di HP saat GET berjalan: perubahan HP '
    'bertahan dari pull; push berikutnya menerapkan hapus menang (SY-7)',
    () async {
      final synced = await addSynced();

      await pullWhile(() async {
        server.deleteOnServer(synced.remoteId);
        await editPrice(synced.id, 70000);
      });

      expect((await rowOf(synced.id))!.priceIdr, 70000);

      final next = await service().syncAndPull();
      expect(next.deletedElsewhere, 1);
      expect(await rowOf(synced.id), isNull);
    },
  );
}
