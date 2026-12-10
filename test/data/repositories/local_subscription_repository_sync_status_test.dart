import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/database/sync_state.dart';
import 'package:subscription_tracker/data/repositories/local_subscription_repository.dart';
import 'package:subscription_tracker/data/repositories/sync_status_store.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

// Tugas B.3.5: jumlah perubahan belum terkirim dan gagal untuk bagian Akun
// (SY-8, SY-10).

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

  Future<void> setState(
    int id,
    SyncState state, {
    int? remoteId,
    String? error,
  }) => (db.update(db.subscriptions)..where((s) => s.id.equals(id))).write(
    SubscriptionsCompanion(
      syncState: Value(state),
      remoteId: remoteId == null ? const Value.absent() : Value(remoteId),
      remoteVersion: remoteId == null ? const Value.absent() : const Value(0),
      syncError: Value(error),
    ),
  );

  Future<SyncCounts> counts() => repo.watchSyncCounts().first;

  test('database kosong → 0 dan 0', () async {
    expect(await counts(), const SyncCounts());
  });

  test('pendingCreate, pendingUpdate, dan tombstone dihitung belum '
      'terkirim; synced tidak; failed dihitung terpisah', () async {
    final created = await repo.add(monthly('Baru'));
    final updated = await repo.add(monthly('Diubah'));
    final deleted = await repo.add(monthly('Dihapus'));
    final synced = await repo.add(monthly('Tersinkron'));
    final failed = await repo.add(monthly('Ditolak'));

    await setState(updated.id!, SyncState.pendingUpdate, remoteId: 11);
    await setState(deleted.id!, SyncState.synced, remoteId: 12);
    await repo.delete(deleted.id!); // tombstone
    await setState(synced.id!, SyncState.synced, remoteId: 13);
    await setState(failed.id!, SyncState.failed, error: 'billingMonth');

    expect(created.id, isNotNull);
    expect(await counts(), const SyncCounts(pending: 3, failed: 1));
  });

  test('jumlah dikirim ulang saat tabel berubah', () async {
    final emitted = <SyncCounts>[];
    final subscription = repo.watchSyncCounts().listen(emitted.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    final saved = await repo.add(monthly('Netflix'));
    await pumpEventQueue();
    await setState(saved.id!, SyncState.synced, remoteId: 1);
    await pumpEventQueue();

    expect(emitted, const [SyncCounts(), SyncCounts(pending: 1), SyncCounts()]);
  });
}
