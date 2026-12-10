import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/database/sync_state.dart';
import 'package:subscription_tracker/data/repositories/local_subscription_repository.dart';
import 'package:subscription_tracker/data/repositories/scheduling_subscription_repository.dart';
import 'package:subscription_tracker/data/services/subscription_maintenance_service.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/utils/serial_task_queue.dart';

import '../../fakes/fake_notification_service.dart';

// Penandaan status sinkron (B.3.1, architecture.md 7.4.2). Test lama
// repository ada di local_subscription_repository_test.dart dan tidak diubah.

void main() {
  late AppDatabase db;
  late LocalSubscriptionRepository repo;
  final now = DateTime(2026, 12, 10, 9);

  // Isi notifikasi memakai format tanggal Indonesia.
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = LocalSubscriptionRepository(db, clock: () => now);
  });

  tearDown(() => db.close());

  Subscription monthly({String name = 'Spotify'}) => Subscription(
    name: name,
    priceIdr: 54990,
    billingPeriod: BillingPeriod.monthly,
    billingDay: 31,
    nextPaymentDate: DateTime.utc(2026, 12, 31),
    status: SubscriptionStatus.active,
    statusChangedAt: DateTime.utc(2026, 12, 1),
    createdAt: DateTime(2000),
    updatedAt: DateTime(2000),
  );

  /// Baris mentah, termasuk tombstone yang disembunyikan repository.
  Future<SubscriptionRow?> rowOf(int id) => (db.select(
    db.subscriptions,
  )..where((s) => s.id.equals(id))).getSingleOrNull();

  /// Menyiapkan keadaan yang nanti ditulis petugas sinkronisasi (B.3.3).
  Future<void> markSync(
    int id,
    SyncState state, {
    int? remoteId,
    int? remoteVersion,
    String? syncError,
  }) => (db.update(db.subscriptions)..where((s) => s.id.equals(id))).write(
    SubscriptionsCompanion(
      syncState: Value(state),
      remoteId: Value(remoteId),
      remoteVersion: Value(remoteVersion),
      syncError: Value(syncError),
    ),
  );

  /// Langganan yang sudah terkirim ke server (remoteId 501, version 4).
  Future<Subscription> addSynced() async {
    final added = await repo.add(monthly());
    await markSync(
      added.id!,
      SyncState.synced,
      remoteId: 501,
      remoteVersion: 4,
    );
    return added;
  }

  group('add', () {
    test(
      'pendingCreate dengan clientRef baru, belum ada data server',
      () async {
        final added = await repo.add(monthly());

        final row = await rowOf(added.id!);
        expect(row?.syncState, SyncState.pendingCreate);
        expect(row?.clientRef, matches(RegExp(r'^[A-Za-z0-9_-]{22}$')));
        expect(row?.remoteId, isNull);
        expect(row?.remoteVersion, isNull);
        expect(row?.syncError, isNull);
      },
    );

    test('setiap langganan mendapat clientRef berbeda', () async {
      final a = await repo.add(monthly(name: 'A'));
      final b = await repo.add(monthly(name: 'B'));

      expect(
        (await rowOf(a.id!))?.clientRef,
        isNot((await rowOf(b.id!))?.clientRef),
      );
    });
  });

  group('update', () {
    test('belum pernah terkirim tetap pendingCreate', () async {
      final added = await repo.add(monthly());

      await repo.update(added.copyWith(name: 'Spotify Duo'));

      expect((await rowOf(added.id!))?.syncState, SyncState.pendingCreate);
    });

    test(
      'synced → pendingUpdate; clientRef, remoteId, remoteVersion tetap',
      () async {
        final added = await addSynced();
        final before = await rowOf(added.id!);

        await repo.update(added.copyWith(name: 'Spotify Duo'));

        final row = await rowOf(added.id!);
        expect(row?.syncState, SyncState.pendingUpdate);
        expect(row?.name, 'Spotify Duo');
        expect(row?.clientRef, before?.clientRef);
        expect(row?.remoteId, 501);
        expect(row?.remoteVersion, 4);
      },
    );

    test('pendingUpdate tetap pendingUpdate', () async {
      final added = await addSynced();
      await repo.update(added.copyWith(name: 'Satu'));

      await repo.update(added.copyWith(name: 'Dua'));

      expect((await rowOf(added.id!))?.syncState, SyncState.pendingUpdate);
    });

    test(
      'failed yang sudah punya remoteId → pendingUpdate, syncError hilang',
      () async {
        final added = await repo.add(monthly());
        await markSync(
          added.id!,
          SyncState.failed,
          remoteId: 501,
          remoteVersion: 2,
          syncError: 'Nama terlalu panjang',
        );

        await repo.update(added.copyWith(name: 'Spotify'));

        final row = await rowOf(added.id!);
        expect(row?.syncState, SyncState.pendingUpdate);
        expect(row?.syncError, isNull);
      },
    );

    test(
      'failed yang belum punya remoteId → pendingCreate, syncError hilang',
      () async {
        final added = await repo.add(monthly());
        await markSync(
          added.id!,
          SyncState.failed,
          syncError: 'Nama terlalu panjang',
        );

        await repo.update(added.copyWith(name: 'Spotify'));

        final row = await rowOf(added.id!);
        expect(row?.syncState, SyncState.pendingCreate);
        expect(row?.syncError, isNull);
      },
    );

    test(
      'tombstone tidak bisa diubah (StateError, seperti id yang tidak ada)',
      () async {
        final added = await addSynced();
        await repo.delete(added.id!);

        await expectLater(
          repo.update(added.copyWith(name: 'Hidup lagi')),
          throwsStateError,
        );
        expect((await rowOf(added.id!))?.name, 'Spotify');
        expect((await rowOf(added.id!))?.syncState, SyncState.pendingDelete);
      },
    );
  });

  group('delete', () {
    test('belum pernah terkirim → baris langsung dihapus', () async {
      final added = await repo.add(monthly());

      await repo.delete(added.id!);

      expect(await rowOf(added.id!), isNull);
    });

    test('sudah terkirim → tombstone pendingDelete, isi lain tetap', () async {
      final added = await addSynced();
      final before = await rowOf(added.id!);

      await repo.delete(added.id!);

      final row = await rowOf(added.id!);
      expect(row?.syncState, SyncState.pendingDelete);
      expect(row?.remoteId, 501);
      expect(row?.remoteVersion, 4);
      expect(row?.clientRef, before?.clientRef);
      expect(row?.name, before?.name);
    });

    test('pendingUpdate yang dihapus → tombstone', () async {
      final added = await addSynced();
      await repo.update(added.copyWith(name: 'Spotify Duo'));

      await repo.delete(added.id!);

      expect((await rowOf(added.id!))?.syncState, SyncState.pendingDelete);
    });

    test(
      'failed yang sudah punya remoteId → tombstone, syncError hilang',
      () async {
        final added = await repo.add(monthly());
        await markSync(
          added.id!,
          SyncState.failed,
          remoteId: 501,
          remoteVersion: 2,
          syncError: 'Ditolak',
        );

        await repo.delete(added.id!);

        final row = await rowOf(added.id!);
        expect(row?.syncState, SyncState.pendingDelete);
        expect(row?.syncError, isNull);
      },
    );

    test('menghapus tombstone lagi tidak mengubah apa-apa', () async {
      final added = await addSynced();
      await repo.delete(added.id!);
      final tombstone = await rowOf(added.id!);

      await repo.delete(added.id!);

      expect(await rowOf(added.id!), tombstone);
    });
  });

  group('tombstone disembunyikan', () {
    test('getById menghasilkan null', () async {
      final added = await addSynced();

      await repo.delete(added.id!);

      expect(await repo.getById(added.id!), isNull);
    });

    test('watchAll tidak menampilkannya, langsung setelah hapus', () async {
      final kept = await repo.add(monthly(name: 'Netflix'));
      final deleted = await addSynced();
      final emissions = <List<int?>>[];
      final sub = repo.watchAll().listen(
        (list) => emissions.add([for (final s in list) s.id]),
      );
      await pumpEventQueue();

      await repo.delete(deleted.id!);
      await pumpEventQueue();
      await sub.cancel();

      expect(emissions.first, containsAll([kept.id, deleted.id]));
      expect(emissions.last, [kept.id]);
    });
  });

  group('pengingat (BR-10)', () {
    late FakeNotificationService notifications;
    late SerialTaskQueue queue;
    late SchedulingSubscriptionRepository scheduling;

    setUp(() {
      notifications = FakeNotificationService();
      queue = SerialTaskQueue();
      scheduling = SchedulingSubscriptionRepository(
        repo,
        notifications,
        queue: queue,
        clock: () => now,
      );
    });

    bool hasReminderFor(int id) =>
        notifications.scheduled.keys.any((key) => key ~/ 10 == id);

    test('hapus langganan terkirim membatalkan pengingat walau baris masih tombstone', () async {
      final added = await scheduling.add(monthly());
      final id = added.id!;
      await markSync(id, SyncState.synced, remoteId: 501, remoteVersion: 1);
      expect(hasReminderFor(id), isTrue);

      await scheduling.delete(id);

      expect((await rowOf(id))?.syncState, SyncState.pendingDelete);
      expect(hasReminderFor(id), isFalse);
      expect(
        notifications.cancelledIds,
        containsAll([id * 10, id * 10 + 1, id * 10 + 2]),
      );
    });

    test('rescheduleAll tidak menjadwalkan tombstone (BR-11)', () async {
      final kept = await scheduling.add(monthly(name: 'Netflix'));
      final deleted = await scheduling.add(monthly());
      await markSync(
        deleted.id!,
        SyncState.synced,
        remoteId: 501,
        remoteVersion: 1,
      );
      await scheduling.delete(deleted.id!);

      await SubscriptionMaintenanceService(
        repo,
        notifications,
        queue: queue,
        clock: () => now,
      ).rescheduleAll();

      expect(hasReminderFor(kept.id!), isTrue);
      expect(hasReminderFor(deleted.id!), isFalse);
    });
  });
}
