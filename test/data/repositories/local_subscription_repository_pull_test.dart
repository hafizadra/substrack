import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/api/subscription_dto.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/database/sync_state.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/repositories/subscription_repository.dart';
import 'package:subscription_tracker/data/repositories/subscription_sync_store.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

import '../../fakes/sync_dtos.dart';
import '../../helpers/test_providers.dart';

// Tugas B.3.4: SubscriptionSyncStore.applyServerList (pull) di
// LocalSubscriptionRepository, architecture.md 7.4.3. Tabel penggabungan per
// kasus; SY-4, SY-9, SY-16, R5.

void main() {
  late ProviderContainer container;

  setUp(() => container = createTestContainer());
  tearDown(() => container.dispose());

  SubscriptionRepository repo() =>
      container.read(subscriptionRepositoryProvider);
  SubscriptionSyncStore store() =>
      container.read(subscriptionSyncStoreProvider);
  AppDatabase db() => container.read(appDatabaseProvider);

  Future<List<SubscriptionRow>> allRows() => (db().select(
    db().subscriptions,
  )..orderBy([(s) => OrderingTerm.asc(s.id)])).get();

  Future<SubscriptionRow?> rowOf(int id) => (db().select(
    db().subscriptions,
  )..where((s) => s.id.equals(id))).getSingleOrNull();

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

  /// Baris lokal yang sudah terkirim: `synced` dengan [remoteId].
  Future<({int id, SubscriptionDto server})> addSynced({
    String name = 'Netflix',
    required int remoteId,
    int version = 0,
  }) async {
    final added = await repo().add(monthly(name: name));
    final change = (await store().pendingChanges()).singleWhere(
      (c) => c.localId == added.id,
    );
    final server = withRemote(
      change.content,
      remoteId: remoteId,
      version: version,
    );
    final write = await store().markPushed(change, server);
    expect(write.applied, isTrue);
    return (id: added.id!, server: server);
  }

  Future<PullResult> apply(
    List<SubscriptionDto> server, {
    Subscription Function(Subscription)? refresh,
  }) => store().applyServerList(server, refresh: refresh ?? (s) => s);

  group('baris server yang belum ada di HP', () {
    test('ditambah dengan ID lokal baru, synced, clientRef/remoteId/version '
        'dari server (SY-4)', () async {
      final existing = await addSynced(remoteId: 1);

      final result = await apply([
        existing.server,
        serverDto(id: 7, clientRef: 'ref-baru', name: 'Spotify', version: 2),
      ]);

      expect(result.added, 1);
      final rows = await allRows();
      expect(rows, hasLength(2));
      final added = rows.last;
      expect(added.id, isNot(existing.id));
      expect(added.name, 'Spotify');
      expect(added.remoteId, 7);
      expect(added.clientRef, 'ref-baru');
      expect(added.remoteVersion, 2);
      expect(added.syncState, SyncState.synced);
      expect((await repo().getById(added.id))?.name, 'Spotify');
    });

    test('kategori atau katalog tidak dikenal: dilewati, baris lain tetap '
        'ditambah', () async {
      final result = await apply([
        serverDto(id: 1, clientRef: 'a', categoryId: 9999),
        serverDto(id: 2, clientRef: 'b', catalogServiceId: 9999),
        serverDto(id: 3, clientRef: 'c', name: 'Valid', categoryId: 1),
      ]);

      expect(result.added, 1);
      expect(result.skipped, 2);
      expect((await allRows()).single.name, 'Valid');
    });

    test('clientRef sudah dipakai baris lokal yang belum terkirim: dilewati '
        'tanpa error', () async {
      final added = await repo().add(monthly());
      final local = (await rowOf(added.id!))!;

      final result = await apply([
        serverDto(id: 5, clientRef: local.clientRef, name: 'Dari server'),
      ]);

      expect(result.skipped, 1);
      final rows = await allRows();
      expect(rows.single.name, 'Netflix');
      expect(rows.single.syncState, SyncState.pendingCreate);
      expect(rows.single.remoteId, isNull);
    });
  });

  group('baris synced', () {
    test('isi beda di server: ditimpa, ID lokal tetap (R5)', () async {
      final synced = await addSynced(remoteId: 1);

      final result = await apply([
        withRemote(synced.server, remoteId: 1, version: 3, price: 65000),
      ]);

      expect(result.updated, 1);
      final row = (await rowOf(synced.id))!;
      expect(row.priceIdr, 65000);
      expect(row.remoteVersion, 3);
      expect(row.syncState, SyncState.synced);
      expect(await allRows(), hasLength(1));
    });

    test('isi sama, version naik: hanya remoteVersion', () async {
      final synced = await addSynced(remoteId: 1);
      final before = (await rowOf(synced.id))!;

      final result = await apply([
        withRemote(synced.server, remoteId: 1, version: 4),
      ]);

      expect(result.versionOnly, 1);
      expect(result.updated, 0);
      expect(result.changedContent, isFalse);
      final after = (await rowOf(synced.id))!;
      expect(after.remoteVersion, 4);
      expect(after.updatedAt, before.updatedAt);
    });

    test('sama persis: tidak ada perubahan', () async {
      final synced = await addSynced(remoteId: 1);

      final result = await apply([synced.server]);

      expect(result.changedContent, isFalse);
      expect(result.versionOnly, 0);
    });

    test('hilang dari daftar server: dihapus (SY-4)', () async {
      final kept = await addSynced(name: 'Netflix', remoteId: 1);
      final gone = await addSynced(name: 'Spotify', remoteId: 2);

      final result = await apply([kept.server]);

      expect(result.removed, 1);
      expect(await rowOf(gone.id), isNull);
      expect(await rowOf(kept.id), isNotNull);
    });

    test(
      'kategori tidak dikenal saat menimpa: isi lama dipertahankan',
      () async {
        final synced = await addSynced(remoteId: 1);

        final result = await apply([
          serverDto(
            id: 1,
            clientRef: synced.server.clientRef,
            price: 1,
            version: 1,
            categoryId: 9999,
          ),
        ]);

        expect(result.skipped, 1);
        expect(result.removed, 0);
        expect((await rowOf(synced.id))!.priceIdr, 54990);
      },
    );
  });

  group('baris yang belum terkirim tidak disentuh (SY-9)', () {
    test('pendingUpdate: isi pengguna tetap walaupun server beda', () async {
      final synced = await addSynced(remoteId: 1);
      final current = await repo().getById(synced.id);
      await repo().update(current!.copyWith(priceIdr: 70000));

      final result = await apply([
        withRemote(synced.server, remoteId: 1, version: 2, price: 65000),
      ]);

      expect(result.untouched, 1);
      final row = (await rowOf(synced.id))!;
      expect(row.priceIdr, 70000);
      expect(row.syncState, SyncState.pendingUpdate);
      expect(row.remoteVersion, 0);
    });

    test('pendingCreate dan failed tidak dihapus walaupun tidak ada di '
        'server', () async {
      final created = await repo().add(monthly(name: 'Baru'));
      final failing = await addSynced(name: 'Ditolak', remoteId: 1);
      await db().customStatement(
        "UPDATE subscriptions SET sync_state = 'failed' WHERE id = ?",
        [failing.id],
      );

      final result = await apply(const []);

      expect(result.removed, 0);
      expect(await rowOf(created.id!), isNotNull);
      expect((await rowOf(failing.id))!.syncState, SyncState.failed);
    });

    test(
      'tombstone tidak dihidupkan lagi walaupun masih ada di server',
      () async {
        final synced = await addSynced(remoteId: 1);
        await repo().delete(synced.id);

        final result = await apply([
          withRemote(synced.server, remoteId: 1, version: 2, price: 65000),
        ]);

        expect(result.untouched, 1);
        expect(result.added, 0);
        final rows = await allRows();
        expect(rows.single.syncState, SyncState.pendingDelete);
        expect(rows.single.priceIdr, 54990);
        expect(await repo().getById(synced.id), isNull);
      },
    );
  });

  group('daftar server kosong (SY-16)', () {
    test('semua baris synced dihapus, yang belum terkirim bertahan', () async {
      await addSynced(name: 'A', remoteId: 1);
      await addSynced(name: 'B', remoteId: 2);
      final pending = await repo().add(monthly(name: 'Belum terkirim'));

      final result = await apply(const []);

      expect(result.removed, 2);
      final rows = await allRows();
      expect(rows.single.id, pending.id);
      expect(rows.single.syncState, SyncState.pendingCreate);
    });
  });

  group('id server dipakai ulang (database server dibuat ulang)', () {
    test('clientRef beda: baris lokal synced dihapus, baris server ditambah '
        'sebagai baris baru', () async {
      final old = await addSynced(name: 'Lama', remoteId: 1);

      final result = await apply([
        serverDto(id: 1, clientRef: 'ref-lain', name: 'Baru'),
      ]);

      expect(result.removed, 1);
      expect(result.added, 1);
      final row = (await allRows()).single;
      expect(row.id, isNot(old.id));
      expect(row.name, 'Baru');
      expect(row.remoteId, 1);
    });

    test('baris lokal belum terkirim: baris server dilewati', () async {
      final old = await addSynced(name: 'Lama', remoteId: 1);
      final current = await repo().getById(old.id);
      await repo().update(current!.copyWith(priceIdr: 70000));

      final result = await apply([
        serverDto(id: 1, clientRef: 'ref-lain', name: 'Baru'),
      ]);

      expect(result.skipped, 1);
      final row = (await allRows()).single;
      expect(row.name, 'Lama');
      expect(row.syncState, SyncState.pendingUpdate);
    });
  });

  group('rutinitas harian pada baris tarikan', () {
    Subscription raisePrice(Subscription s) =>
        s.copyWith(priceIdr: s.priceIdr + 1);

    test(
      'baris baru yang berubah: pendingUpdate dengan version server',
      () async {
        final result = await apply([
          serverDto(id: 3, clientRef: 'a', version: 5),
        ], refresh: raisePrice);

        expect(result.added, 1);
        expect(result.refreshed, 1);
        final row = (await allRows()).single;
        expect(row.priceIdr, 54991);
        expect(row.syncState, SyncState.pendingUpdate);
        expect(row.remoteVersion, 5);
        expect(row.remoteId, 3);
      },
    );

    test('baris yang ditimpa juga dijalankan rutinitas; baris yang tidak '
        'ditulis tidak', () async {
      final changed = await addSynced(name: 'A', remoteId: 1);
      final same = await addSynced(name: 'B', remoteId: 2);

      final result = await apply([
        withRemote(changed.server, remoteId: 1, version: 1, price: 60000),
        same.server,
      ], refresh: raisePrice);

      expect(result.refreshed, 1);
      expect((await rowOf(changed.id))!.priceIdr, 60001);
      expect((await rowOf(same.id))!.priceIdr, 54990);
      expect((await rowOf(same.id))!.syncState, SyncState.synced);
    });

    test('hasil sama: tetap synced', () async {
      final result = await apply([serverDto(id: 3, clientRef: 'a')]);

      expect(result.refreshed, 0);
      expect((await allRows()).single.syncState, SyncState.synced);
    });
  });

  test(
    'error di tengah membatalkan seluruh penggabungan (satu transaksi)',
    () async {
      final gone = await addSynced(name: 'Akan hilang', remoteId: 1);
      final before = await allRows();

      await expectLater(
        apply([
          serverDto(id: 2, clientRef: 'a', name: 'Valid'),
          // Harga 0 melanggar CHECK Drift (BR-08): INSERT gagal.
          serverDto(id: 3, clientRef: 'b', price: 0),
        ]),
        throwsA(anything),
      );

      final after = await allRows();
      expect(after, before);
      expect(await rowOf(gone.id), isNotNull);
    },
  );

  test('baris server tanpa id ditolak', () async {
    final dto = serverDto(id: 1, clientRef: 'a');
    final noId = SubscriptionDto(
      clientRef: dto.clientRef,
      name: dto.name,
      priceIdr: dto.priceIdr,
      billingPeriod: dto.billingPeriod,
      billingDay: dto.billingDay,
      nextPaymentDate: dto.nextPaymentDate,
      status: dto.status,
      statusChangedAt: dto.statusChangedAt,
      isConverted: dto.isConverted,
      version: 0,
    );

    await expectLater(apply([noId]), throwsArgumentError);
    expect(await allRows(), isEmpty);
  });
}
