import 'dart:convert';

import 'package:dio/dio.dart' show Headers;
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/api/subscription_dto.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/database/sync_state.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/repositories/subscription_repository.dart';
import 'package:subscription_tracker/data/repositories/subscription_sync_store.dart';
import 'package:subscription_tracker/data/services/subscription_sync_service.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

import '../../fakes/fake_notification_service.dart';
import '../../fakes/fake_subscription_server.dart';
import '../../helpers/test_providers.dart';
import '../../fakes/sync_dtos.dart';

// Tugas B.3.4: pull di SubscriptionSyncService.syncAndPull (architecture.md
// 7.4.3): urutan push → pull → rescheduleAll, SY-4, SY-16 dan pengamannya,
// rutinitas harian pada data server yang basi (K2), R5. Perubahan bersamaan
// (SY-9) ada di subscription_sync_pull_concurrency_test.dart.

void main() {
  late FakeSubscriptionServer server;
  late FakeNotificationService notifications;
  late ProviderContainer container;

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    server = FakeSubscriptionServer();
    notifications = FakeNotificationService();
    container = createTestContainer(
      httpAdapter: server,
      notifications: notifications,
    );
  });

  tearDown(() => container.dispose());

  SubscriptionRepository repo() =>
      container.read(subscriptionRepositoryProvider);
  AppDatabase db() => container.read(appDatabaseProvider);
  SubscriptionSyncService service() =>
      container.read(subscriptionSyncServiceProvider);

  Future<List<SubscriptionRow>> allRows() => (db().select(
    db().subscriptions,
  )..orderBy([(s) => OrderingTerm.asc(s.id)])).get();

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

  /// Langganan yang sudah terkirim lewat satu putaran lengkap.
  Future<({int id, int remoteId})> addSynced({String name = 'Netflix'}) async {
    final added = await repo().add(monthly(name: name));
    final report = await service().syncAndPull();
    expect(report.stoppedBy, isNull);
    final row = (await rowOf(added.id!))!;
    expect(row.syncState, SyncState.synced);
    return (id: added.id!, remoteId: row.remoteId!);
  }

  /// "Perangkat lain" menambah langganan di server.
  int addOnServer({String name = 'Spotify', String clientRef = 'ref-lain'}) =>
      server.addOnServer(
        dataJson(serverDto(id: 0, clientRef: clientRef, name: name)),
        clientRef: clientRef,
      );

  /// Pengingat terjadwal milik langganan lokal [id] (`id × 10 + slot`).
  Set<int> remindersOf(int id) =>
      {for (final n in notifications.scheduled.keys) n}
        ..removeWhere((n) => n ~/ 10 != id);

  int requestCount(String request) =>
      server.requests.where((r) => r == request).length;

  group('perubahan dari perangkat lain (SY-4)', () {
    test('tambah: tampil di HP ini dengan ID lokal baru, synced, dan '
        'pengingatnya dijadwalkan', () async {
      final remoteId = addOnServer();

      final report = await service().syncAndPull();

      expect(report.pulled, 1);
      expect(report.stoppedBy, isNull);
      expect(server.requests, ['GET /subscriptions']);
      final row = (await allRows()).single;
      expect(row.name, 'Spotify');
      expect(row.remoteId, remoteId);
      expect(row.syncState, SyncState.synced);
      expect(remindersOf(row.id), isNotEmpty);
    });

    test(
      'ubah: ditimpa dengan ID lokal dan ID pengingat yang sama (R5)',
      () async {
        final synced = await addSynced();
        final remindersBefore = remindersOf(synced.id);
        expect(remindersBefore, isNotEmpty);
        server.editOnServer(synced.remoteId, {'name': 'Netflix Premium'});

        final report = await service().syncAndPull();

        expect(report.pulled, 1);
        final row = (await rowOf(synced.id))!;
        expect(row.name, 'Netflix Premium');
        expect(row.remoteVersion, 1);
        expect(row.syncState, SyncState.synced);
        expect(remindersOf(synced.id), remindersBefore);
        for (final id in remindersBefore) {
          expect(
            notifications.scheduled[id]!.title,
            contains('Netflix Premium'),
          );
        }
      },
    );

    test(
      'hapus: baris dan pengingatnya hilang, langganan lain tetap',
      () async {
        final kept = await addSynced(name: 'Netflix');
        final gone = await addSynced(name: 'Spotify');
        final keptReminders = remindersOf(kept.id);
        expect(remindersOf(gone.id), isNotEmpty);
        server.deleteOnServer(gone.remoteId);

        final report = await service().syncAndPull();

        expect(report.removedByPull, 1);
        expect(await rowOf(gone.id), isNull);
        expect(remindersOf(gone.id), isEmpty);
        expect(remindersOf(kept.id), keptReminders);
      },
    );
  });

  group('urutan satu putaran', () {
    test('push dulu, lalu pull', () async {
      await repo().add(monthly());
      addOnServer();

      final report = await service().syncAndPull();

      expect(server.requests, ['POST /subscriptions', 'GET /subscriptions']);
      expect(report.pushed, 1);
      expect(report.pulled, 1);
      expect(await allRows(), hasLength(2));
    });

    test('sync() tetap push saja: tidak ada GET', () async {
      addOnServer();

      // ignore: invalid_use_of_visible_for_testing_member
      final report = await service().sync();

      expect(server.requests, isEmpty);
      expect(report.pulled, 0);
      expect(await allRows(), isEmpty);
    });

    test('syncAndPull saat sync() berjalan: ulangannya ikut menarik', () async {
      await repo().add(monthly());
      addOnServer();
      final hold = server.hold('POST');

      // ignore: invalid_use_of_visible_for_testing_member
      final pushOnly = service().sync();
      await hold.reached;
      final joined = service().syncAndPull();
      hold.release();
      final report = await joined;

      expect(identical(await pushOnly, report), isTrue);
      expect(server.requests, ['POST /subscriptions', 'GET /subscriptions']);
      expect(report.pulled, 1);
    });

    for (final (label, apply, stop) in [
      (
        'offline',
        (FakeSubscriptionServer s) => s.offline = true,
        SyncStop.unreachable,
      ),
      (
        '401',
        (FakeSubscriptionServer s) => s.unauthorized = true,
        SyncStop.sessionExpired,
      ),
      (
        '5xx',
        (FakeSubscriptionServer s) => s.serverError = true,
        SyncStop.serverError,
      ),
    ]) {
      test(
        'push berhenti karena $label: pull tidak berjalan, data utuh',
        () async {
          final synced = await addSynced();
          await repo().add(monthly(name: 'Belum terkirim'));
          server.requests.clear();
          apply(server);

          final report = await service().syncAndPull();

          expect(report.stoppedBy, stop);
          expect(server.requests, ['POST /subscriptions']);
          expect(await rowOf(synced.id), isNotNull);
          expect(await allRows(), hasLength(2));
        },
      );
    }

    test('GET gagal (offline) tanpa antrean: tidak ada yang dihapus', () async {
      final synced = await addSynced();
      server.offline = true;

      final report = await service().syncAndPull();

      expect(report.stoppedBy, SyncStop.unreachable);
      expect(await rowOf(synced.id), isNotNull);
    });
  });

  group('daftar server kosong (SY-16)', () {
    test('baris synced terhapus beserta pengingatnya; yang belum terkirim '
        'bertahan dan diunggah ulang', () async {
      final a = await addSynced(name: 'A');
      final b = await addSynced(name: 'B');
      // Database server dikosongkan (id tidak diulang dari 1).
      server.rows.clear();
      final pending = await repo().add(monthly(name: 'Belum terkirim'));

      final report = await service().syncAndPull();

      expect(report.pushed, 1);
      expect(report.removedByPull, 2);
      final row = (await allRows()).single;
      expect(row.id, pending.id);
      expect(row.syncState, SyncState.synced);
      expect(server.rows.values.single['name'], 'Belum terkirim');
      expect(remindersOf(a.id), isEmpty);
      expect(remindersOf(b.id), isEmpty);
      expect(remindersOf(pending.id!), isNotEmpty);
    });
  });

  group('jawaban rusak atau sebagian tidak menghapus apa pun (SY-16)', () {
    late ({int id, int remoteId}) synced;
    late Map<String, Object?> validRow;

    setUp(() async {
      synced = await addSynced();
      validRow = Map.of(server.rows[synced.remoteId]!);
    });

    Future<void> expectNothingRemoved(
      ({int status, String body, String contentType}) response,
    ) async {
      server.listResponse = response;
      final before = await allRows();

      final report = await service().syncAndPull();

      expect(report.stoppedBy, SyncStop.unexpected);
      expect(report.removedByPull, 0);
      expect(await allRows(), before);
    }

    const json = Headers.jsonContentType;

    test('halaman HTML dengan status 200', () async {
      await expectNothingRemoved((
        status: 200,
        body: '<html>Masuk ke Wi-Fi</html>',
        contentType: 'text/html',
      ));
    });

    test('JSON terpotong', () async {
      await expectNothingRemoved((
        status: 200,
        body: jsonEncode([validRow]).substring(0, 40),
        contentType: json,
      ));
    });

    test('satu item tidak valid: seluruh daftar ditolak', () async {
      await expectNothingRemoved((
        status: 200,
        body: jsonEncode([
          {'id': 99, 'name': 'rusak'},
        ]),
        contentType: json,
      ));
    });

    test('status 2xx selain 200', () async {
      await expectNothingRemoved((status: 202, body: '[]', contentType: json));
    });

    test('id ganda', () async {
      await expectNothingRemoved((
        status: 200,
        body: jsonEncode([
          validRow,
          {...validRow, 'clientRef': 'ref-lain'},
        ]),
        contentType: json,
      ));
    });

    test('clientRef ganda', () async {
      await expectNothingRemoved((
        status: 200,
        body: jsonEncode([
          validRow,
          {...validRow, 'id': 99},
        ]),
        contentType: json,
      ));
    });

    test('pembanding: [] yang sah memang menghapus', () async {
      server.listResponse = (status: 200, body: '[]', contentType: json);

      final report = await service().syncAndPull();

      expect(report.stoppedBy, isNull);
      expect(report.removedByPull, 1);
      expect(await rowOf(synced.id), isNull);
    });
  });

  group('rescheduleAll hanya bila ada perubahan', () {
    test(
      'tanpa perubahan atau hanya version naik: tidak dijadwalkan ulang',
      () async {
        final synced = await addSynced();
        final scheduledCalls = notifications.cancelledIds.length;

        await service().syncAndPull();
        server.touchOnServer(synced.remoteId);
        final report = await service().syncAndPull();

        expect(report.pulled, 0);
        expect((await rowOf(synced.id))!.remoteVersion, 1);
        expect(notifications.cancelledIds, hasLength(scheduledCalls));
      },
    );

    test('ada perubahan dari server: dijadwalkan ulang', () async {
      final synced = await addSynced();
      final scheduledCalls = notifications.cancelledIds.length;
      server.editOnServer(synced.remoteId, {'priceIdr': 65000});

      await service().syncAndPull();

      expect(notifications.cancelledIds.length, greaterThan(scheduledCalls));
    });
  });

  group('data server yang basi: rutinitas harian (K2)', () {
    SubscriptionSyncService serviceAt(
      DateTime now, {
      SubscriptionSyncStore Function(SubscriptionSyncStore)? wrapStore,
    }) {
      final store = container.read(subscriptionSyncStoreProvider);
      final created = SubscriptionSyncService(
        store: wrapStore == null ? store : wrapStore(store),
        api: container.read(subscriptionApiProvider),
        maintenance: container.read(subscriptionMaintenanceServiceProvider),
        tokenStorage: container.read(tokenStorageProvider),
        clock: () => now,
      );
      addTearDown(created.dispose);
      return created;
    }

    int addStaleOnServer() => server.addOnServer(
      dataJson(
        serverDto(id: 0, clientRef: 'basi', nextPaymentDate: '2026-11-15'),
      ),
      clientRef: 'basi',
    );

    test('tanggal tagihan yang lewat dimajukan (BR-03), lalu langsung '
        'dikirim lewat satu ulangan', () async {
      final remoteId = addStaleOnServer();

      final report = await serviceAt(DateTime(2026, 12, 10)).syncAndPull();

      expect(report.stoppedBy, isNull);
      expect(report.pulled, 1);
      expect(report.refreshedAfterPull, 1);
      expect(server.requests, [
        'GET /subscriptions',
        'PUT /subscriptions/$remoteId',
        'GET /subscriptions',
      ]);
      expect(server.rows[remoteId]!['nextPaymentDate'], '2026-12-15');
      expect(server.rows[remoteId]!['version'], 1);
      final row = (await allRows()).single;
      expect(row.nextPaymentDate, '2026-12-15');
      expect(row.syncState, SyncState.synced);
      expect(row.remoteVersion, 1);
    });

    test('ulangan dibatasi sekali per panggilan', () async {
      addOnServer();

      final report = await serviceAt(
        DateTime(2026, 12, 10),
        wrapStore: _AlwaysRefreshedStore.new,
      ).syncAndPull();

      expect(report.stoppedBy, isNull);
      expect(requestCount('GET /subscriptions'), 2);
    });

    test('data yang tidak basi tidak berubah', () async {
      addOnServer();

      final report = await serviceAt(DateTime(2026, 12, 10)).syncAndPull();

      expect(report.refreshedAfterPull, 0);
      expect(server.requests, ['GET /subscriptions']);
      expect((await allRows()).single.syncState, SyncState.synced);
    });
  });

  test('SyncReport.merge menjumlahkan kolom pull', () {
    const a = SyncReport(pulled: 1, removedByPull: 2, refreshedAfterPull: 3);
    const b = SyncReport(pulled: 10, removedByPull: 20, refreshedAfterPull: 30);

    final merged = a.merge(b);

    expect(merged.pulled, 11);
    expect(merged.removedByPull, 22);
    expect(merged.refreshedAfterPull, 33);
  });
}

/// Store yang selalu melaporkan baris "diubah rutinitas", untuk menguji
/// bahwa ulangan K2 hanya terjadi sekali per panggilan.
class _AlwaysRefreshedStore implements SubscriptionSyncStore {
  _AlwaysRefreshedStore(this._inner);

  final SubscriptionSyncStore _inner;

  @override
  Future<PullResult> applyServerList(
    List<SubscriptionDto> server, {
    required Subscription Function(Subscription) refresh,
  }) async {
    await _inner.applyServerList(server, refresh: refresh);
    return const PullResult(refreshed: 1);
  }

  @override
  Future<List<PendingChange>> pendingChanges() => _inner.pendingChanges();

  @override
  Future<bool> markCreateAttempted(PendingChange change) =>
      _inner.markCreateAttempted(change);

  @override
  Future<void> clearCreateAttempted(PendingChange change) =>
      _inner.clearCreateAttempted(change);

  @override
  Future<StoreWrite> markPushed(PendingChange change, SubscriptionDto saved) =>
      _inner.markPushed(change, saved);

  @override
  Future<StoreWrite> markCreatedWithNewerLocal(
    PendingChange change,
    SubscriptionDto saved,
  ) => _inner.markCreatedWithNewerLocal(change, saved);

  @override
  Future<StoreWrite> acceptServerVersion(
    PendingChange change,
    SubscriptionDto server,
  ) => _inner.acceptServerVersion(change, server);

  @override
  Future<StoreWrite> overwriteWithServer(
    PendingChange change,
    SubscriptionDto server, {
    required Subscription Function(Subscription) refresh,
  }) => _inner.overwriteWithServer(change, server, refresh: refresh);

  @override
  Future<void> removeTombstone(PendingChange change) =>
      _inner.removeTombstone(change);

  @override
  Future<String?> removeDeletedRemotely(PendingChange change) =>
      _inner.removeDeletedRemotely(change);

  @override
  Future<StoreWrite> markFailed(PendingChange change, String message) =>
      _inner.markFailed(change, message);
}
