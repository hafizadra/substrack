import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/api/subscription_dto.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/database/sync_state.dart';
import 'package:subscription_tracker/data/repositories/local_subscription_repository.dart';
import 'package:subscription_tracker/data/repositories/subscription_sync_store.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

// Tugas B.3.3: SubscriptionSyncStore di LocalSubscriptionRepository
// (architecture.md 7.4.2–7.4.4). Test penandaan B.3.1 ada di
// local_subscription_repository_sync_test.dart dan tidak diubah.

void main() {
  late AppDatabase db;
  late LocalSubscriptionRepository repo;
  final now = DateTime(2026, 12, 10, 9);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = LocalSubscriptionRepository(db, clock: () => now);
  });

  tearDown(() => db.close());

  Subscription monthly({String name = 'Netflix', int price = 54990}) =>
      Subscription(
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

  Future<SubscriptionRow?> rowOf(int id) => (db.select(
    db.subscriptions,
  )..where((s) => s.id.equals(id))).getSingleOrNull();

  Future<SubscriptionRow> row(int id) async {
    final found = await rowOf(id);
    if (found == null) fail('Baris $id tidak ada');
    return found;
  }

  Future<PendingChange> pendingOf(int id) async =>
      (await repo.pendingChanges()).singleWhere((c) => c.localId == id);

  /// Isi server untuk [change]: remoteId [remoteId] (bawaan: remoteId
  /// baris itu, atau 7), [version], dengan perubahan yang diberi.
  SubscriptionDto serverCopy(
    PendingChange change, {
    int? remoteId,
    int version = 0,
    int? price,
    String? name,
    String? nextPaymentDate,
  }) {
    final c = change.content;
    return SubscriptionDto(
      remoteId: remoteId ?? c.remoteId ?? 7,
      clientRef: c.clientRef,
      name: name ?? c.name,
      priceIdr: price ?? c.priceIdr,
      billingPeriod: c.billingPeriod,
      billingDay: c.billingDay,
      billingMonth: c.billingMonth,
      nextPaymentDate: nextPaymentDate ?? c.nextPaymentDate,
      status: c.status,
      statusChangedAt: c.statusChangedAt,
      categoryId: c.categoryId,
      catalogServiceId: c.catalogServiceId,
      reminderDaysBefore: c.reminderDaysBefore,
      trialStartDate: c.trialStartDate,
      trialEndDate: c.trialEndDate,
      priceAfterTrialIdr: c.priceAfterTrialIdr,
      isConverted: c.isConverted,
      version: version,
    );
  }

  /// Baris yang sudah synced dengan remoteId 100 + id lokal, version 0.
  Future<int> addSynced() async {
    final id = (await repo.add(monthly())).id!;
    final change = await pendingOf(id);
    await repo.markPushed(change, serverCopy(change, remoteId: 100 + id));
    return id;
  }

  Future<void> editPrice(int id, int price) async {
    final current = await repo.getById(id);
    await repo.update(current!.copyWith(priceIdr: price));
  }

  group('pendingChanges', () {
    test('hanya pending* termasuk tombstone, urut id', () async {
      final create = (await repo.add(monthly(name: 'A'))).id!;
      final synced = await addSynced();
      final update = await addSynced();
      await editPrice(update, 60000);
      final deleted = await addSynced();
      await repo.delete(deleted);
      final failed = (await repo.add(monthly(name: 'F'))).id!;
      await repo.markFailed(await pendingOf(failed), 'ditolak');

      final changes = await repo.pendingChanges();

      expect(changes.map((c) => c.localId), [create, update, deleted]);
      expect(changes.map((c) => c.syncState), [
        SyncState.pendingCreate,
        SyncState.pendingUpdate,
        SyncState.pendingDelete,
      ]);
      expect(changes.map((c) => c.localId), isNot(contains(synced)));
    });

    test(
      'penanda -1 tidak pernah keluar: version null, createAttempted',
      () async {
        final id = (await repo.add(monthly())).id!;
        expect(await repo.markCreateAttempted(await pendingOf(id)), isTrue);
        expect((await row(id)).remoteVersion, unconfirmedCreateVersion);

        final change = await pendingOf(id);

        expect(change.content.version, isNull);
        expect(change.createAttempted, isTrue);
        expect(change.content.toCreateJson().containsKey('version'), isFalse);
      },
    );
  });

  group('markCreateAttempted, clearCreateAttempted, dan aturan hapus', () {
    test('hapus setelah percobaan POST = tombstone; tanpa percobaan = '
        'langsung (B.3.1 tetap)', () async {
      final tried = (await repo.add(monthly(name: 'A'))).id!;
      final untried = (await repo.add(monthly(name: 'B'))).id!;
      await repo.markCreateAttempted(await pendingOf(tried));

      await repo.delete(tried);
      await repo.delete(untried);

      final tombstone = await row(tried);
      expect(tombstone.syncState, SyncState.pendingDelete);
      expect(tombstone.remoteId, isNull);
      expect(await repo.getById(tried), isNull);
      expect(await rowOf(untried), isNull);
    });

    test('markCreateAttempted: false bila baris sudah tidak ada', () async {
      final id = (await repo.add(monthly())).id!;
      final change = await pendingOf(id);
      await repo.delete(id);

      expect(await repo.markCreateAttempted(change), isFalse);
    });

    test('clearCreateAttempted melepas penanda percobaan ini', () async {
      final id = (await repo.add(monthly())).id!;
      final change = await pendingOf(id);
      await repo.markCreateAttempted(change);

      await repo.clearCreateAttempted(change);

      expect((await row(id)).remoteVersion, isNull);
    });

    test(
      'clearCreateAttempted tidak melepas penanda percobaan sebelumnya',
      () async {
        final id = (await repo.add(monthly())).id!;
        await repo.markCreateAttempted(await pendingOf(id));
        final retry = await pendingOf(id);
        expect(retry.createAttempted, isTrue);

        await repo.clearCreateAttempted(retry);

        expect((await row(id)).remoteVersion, unconfirmedCreateVersion);
      },
    );

    test(
      'clearCreateAttempted menghapus tombstone yang dibuat selama POST',
      () async {
        final id = (await repo.add(monthly())).id!;
        final change = await pendingOf(id);
        await repo.markCreateAttempted(change);
        await repo.delete(id);

        await repo.clearCreateAttempted(change);

        expect(await rowOf(id), isNull);
      },
    );
  });

  group('markPushed', () {
    test(
      'baris tidak berubah: isi server, remoteId, version, synced',
      () async {
        final id = (await repo.add(monthly(name: 'Netflix\u0007'))).id!;
        final change = await pendingOf(id);
        final clientRef = (await row(id)).clientRef;

        final write = await repo.markPushed(
          change,
          serverCopy(change, name: 'Netflix'),
        );

        expect(write.applied, isTrue);
        expect(write.current, isNull);
        final after = await row(id);
        expect(after.name, 'Netflix');
        expect(after.remoteId, 7);
        expect(after.remoteVersion, 0);
        expect(after.syncState, SyncState.synced);
        expect(after.clientRef, clientRef);
      },
    );

    test(
      'diubah selama request: isi pengguna tetap, pendingUpdate (R7)',
      () async {
        final id = (await repo.add(monthly())).id!;
        final change = await pendingOf(id);
        await editPrice(id, 65000);

        final write = await repo.markPushed(change, serverCopy(change));

        expect(write.applied, isFalse);
        expect(write.current?.syncState, SyncState.pendingUpdate);
        final after = await row(id);
        expect(after.priceIdr, 65000);
        expect(after.remoteId, 7);
        expect(after.remoteVersion, 0);
        expect(after.syncState, SyncState.pendingUpdate);
      },
    );

    test('dihapus selama request: tombstone mendapat remoteId', () async {
      final id = (await repo.add(monthly())).id!;
      final change = await pendingOf(id);
      await repo.markCreateAttempted(change);
      await repo.delete(id);

      final write = await repo.markPushed(change, serverCopy(change));

      expect(write.current?.syncState, SyncState.pendingDelete);
      expect(write.current?.content.remoteId, 7);
      expect((await row(id)).syncState, SyncState.pendingDelete);
    });

    test('baris sudah tidak ada: rowGone', () async {
      final id = (await repo.add(monthly())).id!;
      final change = await pendingOf(id);
      await repo.delete(id);

      final write = await repo.markPushed(change, serverCopy(change));

      expect(write.applied, isFalse);
      expect(write.current, isNull);
    });
  });

  test('markCreatedWithNewerLocal: isi lokal tetap, pendingUpdate dengan '
      'remoteId dan version', () async {
    final id = (await repo.add(monthly())).id!;
    final change = await pendingOf(id);

    final write = await repo.markCreatedWithNewerLocal(
      change,
      serverCopy(change, price: 10000, version: 3),
    );

    expect(write.current?.syncState, SyncState.pendingUpdate);
    expect(write.current?.content.version, 3);
    final after = await row(id);
    expect(after.priceIdr, 54990);
    expect(after.remoteId, 7);
    expect(after.remoteVersion, 3);
  });

  group('409', () {
    test('acceptServerVersion: version server, synced', () async {
      final id = await addSynced();
      await editPrice(id, 54990);
      final change = await pendingOf(id);

      final write = await repo.acceptServerVersion(
        change,
        serverCopy(change, version: 4),
      );

      expect(write.applied, isTrue);
      final after = await row(id);
      expect(after.remoteVersion, 4);
      expect(after.syncState, SyncState.synced);
    });

    test(
      'overwriteWithServer: isi server, synced, refresh tidak mengubah',
      () async {
        final id = await addSynced();
        await editPrice(id, 70000);
        final change = await pendingOf(id);

        final write = await repo.overwriteWithServer(
          change,
          serverCopy(change, price: 65000, version: 2),
          refresh: (s) => s,
        );

        expect(write.applied, isTrue);
        expect(write.routineChanged, isFalse);
        final after = await row(id);
        expect(after.priceIdr, 65000);
        expect(after.remoteVersion, 2);
        expect(after.syncState, SyncState.synced);
        expect(after.updatedAt, now);
      },
    );

    test('overwriteWithServer: refresh mengubah → pendingUpdate dengan '
        'version server', () async {
      final id = await addSynced();
      await editPrice(id, 70000);
      final change = await pendingOf(id);

      final write = await repo.overwriteWithServer(
        change,
        serverCopy(change, version: 2, nextPaymentDate: '2020-01-15'),
        refresh: (s) => s.copyWith(nextPaymentDate: DateTime.utc(2027, 1, 15)),
      );

      expect(write.routineChanged, isTrue);
      expect(write.current?.syncState, SyncState.pendingUpdate);
      final after = await row(id);
      expect(after.nextPaymentDate, '2027-01-15');
      expect(after.remoteVersion, 2);
      expect(after.syncState, SyncState.pendingUpdate);
    });

    test(
      'overwriteWithServer: diubah selama request → pengguna menang',
      () async {
        final id = await addSynced();
        await editPrice(id, 70000);
        final change = await pendingOf(id);
        await editPrice(id, 80000);

        final write = await repo.overwriteWithServer(
          change,
          serverCopy(change, price: 65000, version: 2),
          refresh: (s) => fail('refresh tidak boleh dipanggil'),
        );

        expect(write.applied, isFalse);
        final after = await row(id);
        expect(after.priceIdr, 80000);
        expect(after.remoteVersion, 2);
        expect(after.syncState, SyncState.pendingUpdate);
      },
    );
  });

  test('removeTombstone hanya menghapus tombstone', () async {
    final id = await addSynced();
    await repo.delete(id);
    final change = await pendingOf(id);

    await repo.removeTombstone(change);

    expect(await rowOf(id), isNull);
  });

  test('removeDeletedRemotely menghapus walau sedang diubah, mengembalikan '
      'nama terakhir (SY-7)', () async {
    final id = await addSynced();
    await editPrice(id, 70000);
    final change = await pendingOf(id);
    final current = await repo.getById(id);
    await repo.update(current!.copyWith(name: 'Netflix Premium'));

    expect(await repo.removeDeletedRemotely(change), 'Netflix Premium');
    expect(await rowOf(id), isNull);
    expect(await repo.removeDeletedRemotely(change), isNull);
  });

  group('markFailed', () {
    test('tidak berubah → failed dengan pesan (SY-8)', () async {
      final id = (await repo.add(monthly())).id!;

      final write = await repo.markFailed(await pendingOf(id), 'pesan');

      expect(write.applied, isTrue);
      final after = await row(id);
      expect(after.syncState, SyncState.failed);
      expect(after.syncError, 'pesan');
    });

    test('diubah selama request → tetap pending', () async {
      final id = (await repo.add(monthly())).id!;
      final change = await pendingOf(id);
      await editPrice(id, 65000);

      final write = await repo.markFailed(change, 'pesan');

      expect(write.applied, isFalse);
      expect((await row(id)).syncState, SyncState.pendingCreate);
    });
  });
}
