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
import '../../fakes/fake_token_storage.dart';
import '../../helpers/test_providers.dart';

// Tugas B.3.3: SubscriptionSyncService, bagian push (architecture.md
// 7.4.3–7.4.4). Perubahan bersamaan (R7) ada di
// subscription_sync_concurrency_test.dart.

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

  Future<SubscriptionRow?> rowOf(int id) => (db().select(
    db().subscriptions,
  )..where((s) => s.id.equals(id))).getSingleOrNull();

  Future<SubscriptionRow> row(int id) async {
    final found = await rowOf(id);
    if (found == null) fail('Baris $id tidak ada');
    return found;
  }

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

  /// Langganan yang sudah terkirim: id lokal, remoteId di server.
  Future<({int id, int remoteId})> addSynced({String name = 'Netflix'}) async {
    final added = await repo().add(monthly(name: name));
    final id = added.id!;
    final report = await service().sync();
    expect(report.stoppedBy, isNull);
    final synced = await row(id);
    expect(synced.syncState, SyncState.synced);
    return (id: id, remoteId: synced.remoteId!);
  }

  Future<void> editPrice(int id, int price) async {
    final current = await repo().getById(id);
    await repo().update(current!.copyWith(priceIdr: price));
  }

  /// Semua `version` yang pernah dikirim ke server.
  Iterable<Object?> sentVersions() => server.bodies
      .where((b) => b.containsKey('version'))
      .map((b) => b['version']);

  group('pendingCreate → POST', () {
    test('201: remoteId, version 0, synced; body membawa clientRef tanpa '
        'version (SY-1)', () async {
      final added = await repo().add(monthly());

      final report = await service().sync();

      expect(report.pushed, 1);
      expect(report.stoppedBy, isNull);
      final synced = await row(added.id!);
      expect(synced.syncState, SyncState.synced);
      expect(synced.remoteId, 1);
      expect(synced.remoteVersion, 0);
      expect(server.requests, ['POST /subscriptions']);
      expect(server.bodies.single['clientRef'], synced.clientRef);
      expect(server.bodies.single.containsKey('version'), isFalse);
    });

    test('nama dinormalisasi server: isi jawaban yang disimpan, bukan isi '
        'lokal (R4 no. 7)', () async {
      final added = await repo().add(monthly(name: 'Netflix\u0007'));

      await service().sync();

      expect((await row(added.id!)).name, 'Netflix');
    });

    test('jawaban hilang lalu dikirim ulang: server tidak membuat duplikat '
        '(SY-3)', () async {
      final added = await repo().add(monthly());
      server.swallowResponseOf.add('POST');

      final first = await service().sync();

      expect(first.stoppedBy, SyncStop.unreachable);
      expect(server.rows, hasLength(1));
      final waiting = await row(added.id!);
      expect(waiting.syncState, SyncState.pendingCreate);
      expect(waiting.remoteId, isNull);
      expect(waiting.remoteVersion, unconfirmedCreateVersion);

      final second = await service().sync();

      expect(second.pushed, 1);
      expect(server.rows, hasLength(1));
      final synced = await row(added.id!);
      expect(synced.syncState, SyncState.synced);
      expect(synced.remoteId, server.rows.keys.single);
      expect(synced.remoteVersion, 0);
    });

    test(
      'jawaban hilang, lalu diubah: POST 200 berisi lama → PUT isi baru',
      () async {
        final added = await repo().add(monthly());
        server.swallowResponseOf.add('POST');
        await service().sync();
        await editPrice(added.id!, 65000);

        await service().sync();

        expect(server.requests, [
          'POST /subscriptions',
          'POST /subscriptions',
          'PUT /subscriptions/1',
        ]);
        expect(server.rows[1]!['priceIdr'], 65000);
        expect(server.rows[1]!['version'], 1);
        final synced = await row(added.id!);
        expect(synced.syncState, SyncState.synced);
        expect(synced.priceIdr, 65000);
        expect(synced.remoteVersion, 1);
      },
    );

    test('jawaban hilang, lalu dihapus: POST ulang untuk remoteId, lalu '
        'DELETE (catatan B.3.1)', () async {
      final added = await repo().add(monthly());
      server.swallowResponseOf.add('POST');
      await service().sync();

      await repo().delete(added.id!);
      final tombstone = await row(added.id!);
      expect(tombstone.syncState, SyncState.pendingDelete);
      expect(await repo().getById(added.id!), isNull);

      final report = await service().sync();

      expect(report.stoppedBy, isNull);
      expect(server.requests.skip(1), [
        'POST /subscriptions',
        'DELETE /subscriptions/1',
      ]);
      expect(server.rows, isEmpty);
      expect(await rowOf(added.id!), isNull);
    });

    test('offline (koneksi ditolak): penanda dilepas, jadi hapus setelahnya '
        'langsung tanpa POST + DELETE (SY-1)', () async {
      final added = await repo().add(monthly());
      server.offline = true;

      final report = await service().sync();

      expect(report.stoppedBy, SyncStop.unreachable);
      final waiting = await row(added.id!);
      expect(waiting.syncState, SyncState.pendingCreate);
      expect(waiting.remoteVersion, isNull);

      await repo().delete(added.id!);
      expect(await rowOf(added.id!), isNull);
      server.offline = false;
      await service().sync();
      expect(server.requests, ['POST /subscriptions']);
    });

    test(
      'offline setelah percobaan yang tidak terjawab: penanda tetap',
      () async {
        final added = await repo().add(monthly());
        server.swallowResponseOf.add('POST');
        await service().sync();
        server.offline = true;

        await service().sync();

        expect((await row(added.id!)).remoteVersion, unconfirmedCreateVersion);
      },
    );

    test(
      '5xx: penanda tetap, karena server mungkin sudah memprosesnya',
      () async {
        final added = await repo().add(monthly());
        server.serverError = true;

        final report = await service().sync();

        expect(report.stoppedBy, SyncStop.serverError);
        expect((await row(added.id!)).remoteVersion, unconfirmedCreateVersion);
      },
    );
  });

  group('pendingUpdate → PUT', () {
    test('200: version baru, synced', () async {
      final synced = await addSynced();
      await editPrice(synced.id, 65000);
      expect((await row(synced.id)).syncState, SyncState.pendingUpdate);

      final report = await service().sync();

      expect(report.pushed, 1);
      final after = await row(synced.id);
      expect(after.syncState, SyncState.synced);
      expect(after.remoteVersion, 1);
      expect(server.rows[synced.remoteId]!['priceIdr'], 65000);
      expect(server.bodies.last['version'], 0);
    });

    test('409 isi sama: ambil version server, synced, tanpa pemberitahuan '
        '(SY-5)', () async {
      final synced = await addSynced();
      server.touchOnServer(synced.remoteId);
      // Disimpan ulang tanpa perubahan, seperti rutinitas harian di dua HP.
      await editPrice(synced.id, 54990);
      final notices = <SyncNotice>[];
      service().notices.listen(notices.add);

      final report = await service().sync();

      expect(server.requests.skip(1), [
        'PUT /subscriptions/${synced.remoteId}',
        'GET /subscriptions/${synced.remoteId}',
      ]);
      expect(report.updatedElsewhere, 0);
      expect(notices, isEmpty);
      final after = await row(synced.id);
      expect(after.syncState, SyncState.synced);
      expect(after.remoteVersion, 1);
    });

    test('409 isi beda: isi server menang, pemberitahuan, satu PUT saja '
        '(SY-6)', () async {
      final synced = await addSynced();
      server.editOnServer(synced.remoteId, {'priceIdr': 65000});
      await editPrice(synced.id, 70000);
      final notices = <SyncNotice>[];
      service().notices.listen(notices.add);

      final report = await service().sync();
      await pumpEventQueue();

      expect(report.updatedElsewhere, 1);
      expect(notices.map((n) => n.message), [
        'Netflix diperbarui dari perangkat lain.',
      ]);
      final after = await row(synced.id);
      expect(after.priceIdr, 65000);
      expect(after.syncState, SyncState.synced);
      expect(after.remoteVersion, 1);
      expect(server.requests.where((r) => r.startsWith('PUT')), hasLength(1));
      // Pengingat dijadwalkan ulang dengan harga dari server (BR-11).
      final reminder = notifications.scheduled[synced.id * 10];
      expect(reminder?.body, contains('65.000'));
    });

    test('409 isi beda, rutinitas harian mengubahnya lagi: pendingUpdate dan '
        'baru dikirim di putaran berikutnya (BR-03)', () async {
      final synced = await addSynced();
      // Perangkat lain menyimpan tanggal tagihan yang sudah lewat.
      server.editOnServer(synced.remoteId, {
        'priceIdr': 65000,
        'nextPaymentDate': '2020-01-15',
      });
      await editPrice(synced.id, 70000);

      await service().sync();

      final after = await row(synced.id);
      expect(after.priceIdr, 65000);
      expect(after.syncState, SyncState.pendingUpdate);
      expect(after.remoteVersion, 1);
      expect(after.nextPaymentDate.compareTo('2026-01-01'), greaterThan(0));
      // Paling banyak satu 409 per baris per putaran.
      expect(server.requests.where((r) => r.startsWith('PUT')), hasLength(1));

      await service().sync();

      expect(
        server.rows[synced.remoteId]!['nextPaymentDate'],
        after.nextPaymentDate,
      );
      expect((await row(synced.id)).syncState, SyncState.synced);
    });

    test('404: dihapus di perangkat lain → baris dan pengingat dihapus, '
        'walaupun sedang diubah (SY-7)', () async {
      final synced = await addSynced();
      expect(notifications.scheduled.keys, contains(synced.id * 10));
      server.rows.remove(synced.remoteId);
      await editPrice(synced.id, 70000);
      final notices = <SyncNotice>[];
      service().notices.listen(notices.add);

      final report = await service().sync();
      await pumpEventQueue();

      expect(report.deletedElsewhere, 1);
      expect(notices.map((n) => n.message), [
        'Netflix sudah dihapus di perangkat lain.',
      ]);
      expect(await rowOf(synced.id), isNull);
      expect(
        notifications.scheduled.keys.where((k) => k ~/ 10 == synced.id),
        isEmpty,
      );
    });
  });

  group('pendingDelete → DELETE', () {
    test('204: tombstone dihapus, server kosong', () async {
      final synced = await addSynced();
      await repo().delete(synced.id);

      final report = await service().sync();

      expect(report.pushed, 1);
      expect(server.rows, isEmpty);
      expect(await rowOf(synced.id), isNull);
    });

    test('404 dianggap berhasil, tanpa pemberitahuan', () async {
      final synced = await addSynced();
      server.rows.remove(synced.remoteId);
      await repo().delete(synced.id);
      final notices = <SyncNotice>[];
      service().notices.listen(notices.add);

      final report = await service().sync();
      await pumpEventQueue();

      expect(report.stoppedBy, isNull);
      expect(await rowOf(synced.id), isNull);
      expect(notices, isEmpty);
    });
  });

  group('400 VALIDATION (SY-8)', () {
    Subscription weeklyWithSevenDays() => monthly(name: 'Tes Mingguan')
        .copyWith(
          billingPeriod: BillingPeriod.weekly,
          billingDay: 3,
          reminderDaysBefore: () => 7,
        );

    test('baris ditolak menjadi failed; baris lain tetap terkirim', () async {
      final bad = await repo().add(weeklyWithSevenDays());
      final good = await repo().add(monthly());

      final report = await service().sync();

      expect(report.failed, 1);
      expect(report.pushed, 1);
      expect(report.stoppedBy, isNull);
      final failed = await row(bad.id!);
      expect(failed.syncState, SyncState.failed);
      expect(failed.syncError, contains('reminderDaysBefore'));
      expect((await row(good.id!)).syncState, SyncState.synced);
    });

    test('baris failed tidak dikirim lagi sampai diubah pengguna', () async {
      final bad = await repo().add(weeklyWithSevenDays());
      await service().sync();
      final requestsAfterFirst = server.requests.length;

      await service().sync();
      expect(server.requests, hasLength(requestsAfterFirst));

      final current = await repo().getById(bad.id!);
      await repo().update(current!.copyWith(reminderDaysBefore: () => 3));
      final report = await service().sync();

      expect(report.pushed, 1);
      expect((await row(bad.id!)).syncState, SyncState.synced);
    });
  });

  group('401 dan belum masuk', () {
    test(
      '401: putaran berhenti, antrean utuh, token dilaporkan (SY-13)',
      () async {
        final rejected = <String>[];
        container
            .read(sessionRejectionSignalProvider)
            .rejectedTokens
            .listen(rejected.add);
        final first = await repo().add(monthly());
        final second = await repo().add(monthly(name: 'Spotify'));
        server.unauthorized = true;

        final report = await service().sync();
        await pumpEventQueue();

        expect(report.stoppedBy, SyncStop.sessionExpired);
        expect(server.requests, hasLength(1));
        expect(rejected, [testSession.accessToken]);
        for (final id in [first.id!, second.id!]) {
          final waiting = await row(id);
          expect(waiting.syncState, SyncState.pendingCreate);
          expect(waiting.remoteId, isNull);
        }
        expect(await repo().watchAll().first, hasLength(2));
      },
    );

    test('belum masuk: tidak ada request', () async {
      container.dispose();
      container = createTestContainer(
        httpAdapter: server,
        tokenStorage: FakeTokenStorage(),
      );
      await repo().add(monthly());

      final report = await service().sync();

      expect(report.stoppedBy, SyncStop.notSignedIn);
      expect(server.requests, isEmpty);
    });
  });

  group('penanda unconfirmedCreateVersion tidak pernah sampai ke server', () {
    test(
      'POST tidak membawa version; PUT selalu membawa version server',
      () async {
        final added = await repo().add(monthly());
        server.swallowResponseOf.add('POST');
        await service().sync();
        expect((await row(added.id!)).remoteVersion, unconfirmedCreateVersion);
        await editPrice(added.id!, 65000);

        await service().sync();
        await editPrice(added.id!, 70000);
        await service().sync();

        final versions = sentVersions().toList();
        expect(versions, [0, 1]);
        for (final body in server.bodies) {
          expect(body['version'], isNot(unconfirmedCreateVersion));
        }
      },
    );
  });

  test('antrean kosong: tidak ada request', () async {
    final report = await service().sync();

    expect(report.pushed, 0);
    expect(report.stoppedBy, isNull);
    expect(server.requests, isEmpty);
  });
}
