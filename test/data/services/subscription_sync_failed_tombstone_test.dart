import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/database/sync_state.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/repositories/sync_status_store.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

import '../../fakes/fake_subscription_server.dart';
import '../../helpers/test_providers.dart';

// Ditemukan saat uji manual B.3.5 skenario 9 (SY-8): baris yang ditolak
// server (400) tetap memegang penanda "POST pernah dicoba"
// (`unconfirmedCreateVersion` = -1). Menghapusnya membuat tombstone singkat,
// bukan hapus langsung: server memeriksa aturan sebelum `clientRef`, jadi 400
// tidak menjamin baris itu belum pernah tersimpan (architecture.md 7.4.3,
// keputusan B.3.3). Putaran berikutnya mengirim POST ulang, dijawab 400, lalu
// tombstone dibuang. Selama itu bagian Akun menampilkan "1 perubahan belum
// terkirim".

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

  AppDatabase db() => container.read(appDatabaseProvider);

  Future<SubscriptionRow?> rawRow(int id) => (db().select(
    db().subscriptions,
  )..where((s) => s.id.equals(id))).getSingleOrNull();

  Future<SyncCounts> counts() =>
      container.read(syncStatusStoreProvider).watchSyncCounts().first;

  /// Tahunan tanpa bulan tagihan: ditolak server (400 VALIDATION).
  Subscription invalidYearly() => Subscription(
    name: 'Tahunan Rusak',
    priceIdr: 120000,
    billingPeriod: BillingPeriod.yearly,
    billingDay: 10,
    nextPaymentDate: DateTime.utc(2027, 3, 10),
    status: SubscriptionStatus.active,
    statusChangedAt: DateTime.utc(2026, 12, 1),
    createdAt: DateTime(2000),
    updatedAt: DateTime(2000),
  );

  test('baris failed ber-penanda -1 dihapus → tombstone → POST ulang 400 → '
      'tombstone dibuang; belum terkirim 1 lalu 0; server tidak pernah '
      'menyimpannya (SY-8)', () async {
    final repository = container.read(subscriptionRepositoryProvider);
    final service = container.read(subscriptionSyncServiceProvider);
    final id = (await repository.add(invalidYearly())).id!;

    // Putaran pertama: POST dijawab 400 → failed, penanda -1 tetap.
    final first = await service.syncAndPull();
    expect(first.failed, 1);
    final failed = await rawRow(id);
    expect(failed?.syncState, SyncState.failed);
    expect(failed?.remoteVersion, unconfirmedCreateVersion);
    expect(failed?.remoteId, isNull);
    expect(await counts(), const SyncCounts(failed: 1));

    // Hapus: tombstone, bukan hapus langsung.
    await repository.delete(id);
    expect((await rawRow(id))?.syncState, SyncState.pendingDelete);
    expect(await repository.getById(id), isNull);
    expect(await counts(), const SyncCounts(pending: 1));

    // Putaran berikutnya: POST ulang (clientRef sama) dijawab 400, tidak ada
    // DELETE karena server tidak memberi id, lalu tombstone dibuang.
    server.requests.clear();
    final second = await service.syncAndPull();

    expect(second.stoppedBy, isNull);
    expect(second.uploaded, 0);
    expect(server.requests, ['POST /subscriptions', 'GET /subscriptions']);
    expect(await rawRow(id), isNull);
    expect(await counts(), const SyncCounts());
    expect(server.rows, isEmpty);
  });
}
