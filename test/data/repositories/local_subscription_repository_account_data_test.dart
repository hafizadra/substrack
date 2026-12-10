import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/database/sync_state.dart';
import 'package:subscription_tracker/data/repositories/local_subscription_repository.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

// Tugas B.3.6: LocalAccountDataStore untuk Keluar dan penjaga ganti akun
// (S7, SY-11, SY-12, SY-14).

void main() {
  late AppDatabase db;
  late LocalSubscriptionRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = LocalSubscriptionRepository(db, clock: () => DateTime(2026, 12, 10));
  });

  tearDown(() => db.close());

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

  Future<void> setState(int id, SyncState state, {int? remoteId}) =>
      (db.update(db.subscriptions)..where((s) => s.id.equals(id))).write(
        SubscriptionsCompanion(
          syncState: Value(state),
          remoteId: remoteId == null ? const Value.absent() : Value(remoteId),
          remoteVersion: remoteId == null
              ? const Value.absent()
              : const Value(0),
          syncError: state == SyncState.failed
              ? const Value('billingMonth')
              : const Value.absent(),
        ),
      );

  group('unsentCount', () {
    test('database kosong → 0', () async {
      expect(await repo.unsentCount(), 0);
    });

    test('SY-12: pendingCreate, pendingUpdate, tombstone, dan failed '
        'dihitung; synced tidak', () async {
      final created = await repo.add(monthly('Baru'));
      final updated = await repo.add(monthly('Diubah'));
      final deleted = await repo.add(monthly('Dihapus'));
      final synced = await repo.add(monthly('Tersinkron'));
      final failed = await repo.add(monthly('Ditolak'));

      await setState(updated.id!, SyncState.pendingUpdate, remoteId: 11);
      await setState(deleted.id!, SyncState.synced, remoteId: 12);
      await repo.delete(deleted.id!); // tombstone
      await setState(synced.id!, SyncState.synced, remoteId: 13);
      await setState(failed.id!, SyncState.failed);

      expect(created.id, isNotNull);
      expect(await repo.unsentCount(), 4);
    });

    test('semua synced → 0', () async {
      final a = await repo.add(monthly('A'));
      final b = await repo.add(monthly('B'));
      await setState(a.id!, SyncState.synced, remoteId: 1);
      await setState(b.id!, SyncState.synced, remoteId: 2);

      expect(await repo.unsentCount(), 0);
    });
  });

  group('deleteAllSubscriptions', () {
    test(
      'SY-11: semua baris terhapus, termasuk tombstone; kategori tetap',
      () async {
        final categoriesBefore = await db.select(db.categories).get();
        final synced = await repo.add(monthly('Tersinkron'));
        await setState(synced.id!, SyncState.synced, remoteId: 1);
        await repo.delete(synced.id!); // tombstone
        await repo.add(monthly('Baru'));

        await repo.deleteAllSubscriptions();

        expect(await db.select(db.subscriptions).get(), isEmpty);
        expect(await repo.watchAll().first, isEmpty);
        expect(await db.select(db.categories).get(), categoriesBefore);
      },
    );

    test('database kosong → tidak error', () async {
      await repo.deleteAllSubscriptions();
      expect(await db.select(db.subscriptions).get(), isEmpty);
    });

    test('dalam satu transaksi: dijalankan di dalam transaksi yang gagal → '
        'tidak ada yang terhapus', () async {
      await repo.add(monthly('A'));
      await repo.add(monthly('B'));

      await expectLater(
        db.transaction(() async {
          await repo.deleteAllSubscriptions();
          throw StateError('gagal di tengah');
        }),
        throwsStateError,
      );

      expect(await db.select(db.subscriptions).get(), hasLength(2));
    });
  });
}
