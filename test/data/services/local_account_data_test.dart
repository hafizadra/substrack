import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/repositories/local_account_data_store.dart';
import 'package:subscription_tracker/data/repositories/local_subscription_repository.dart';
import 'package:subscription_tracker/data/services/local_account_data.dart';
import 'package:subscription_tracker/data/services/sync_prefs.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/utils/serial_task_queue.dart';

import '../../fakes/fake_notification_service.dart';
import '../../helpers/test_providers.dart';

// Tugas B.3.6: hapus data di HP saat Keluar dan penjaga ganti akun (S7,
// SY-11, SY-14), dengan urutan yang aman (architecture.md 7.4.6).

class _ThrowingCancelAll extends FakeNotificationService {
  @override
  Future<void> cancelAll() async =>
      throw PlatformException(code: 'plugin gagal');
}

class _ThrowingDeleteStore implements LocalAccountDataStore {
  _ThrowingDeleteStore(this._inner);

  final LocalAccountDataStore _inner;

  @override
  Future<int> unsentCount() => _inner.unsentCount();

  @override
  Future<void> deleteAllSubscriptions() async =>
      throw StateError('database gagal');
}

void main() {
  late AppDatabase db;
  late LocalSubscriptionRepository repo;
  late FakeNotificationService notifications;
  late SerialTaskQueue queue;
  final prefs = SyncPrefs();

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = LocalSubscriptionRepository(db);
    notifications = FakeNotificationService();
    queue = SerialTaskQueue();
  });

  tearDown(() => db.close());

  LocalAccountData data({
    LocalAccountDataStore? store,
    FakeNotificationService? notificationService,
  }) => LocalAccountData(
    store: store ?? repo,
    notifications: notificationService ?? notifications,
    reminderQueue: queue,
    prefs: prefs,
  );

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

  Future<void> seedReminder() => notifications.scheduleReminder(
    id: 1,
    date: DateTime(2030, 1, 12, 9),
    title: 'Tagihan Netflix 3 hari lagi',
    body: 'Rp54.990',
  );

  Map<String, Object> statusPrefs({int? owner}) => {
    SyncPrefs.lastSyncedAtKey: 1765000000000,
    SyncPrefs.initialUploadDoneKey: true,
    SyncPrefs.initialUploadCountKey: 2,
    SyncPrefs.lastUserIdKey: ?owner,
  };

  group('erase (SY-11)', () {
    test('langganan, pengingat, dan status sinkron dihapus; last_user_id '
        'tetap', () async {
      setTestSharedPreferences(statusPrefs(owner: 7));
      await repo.add(monthly('Netflix'));
      await seedReminder();

      await data().erase();

      expect(await db.select(db.subscriptions).get(), isEmpty);
      expect(notifications.scheduled, isEmpty);
      expect(await prefs.lastSyncedAt(), isNull);
      expect(await prefs.recordUploads(0, completed: true), isNull);
      expect(await prefs.lastUserId(), 7);
    });

    test(
      'cancelAll gagal → tidak ada yang berubah, error diteruskan',
      () async {
        setTestSharedPreferences(statusPrefs());
        await repo.add(monthly('Netflix'));

        await expectLater(
          data(notificationService: _ThrowingCancelAll()).erase(),
          throwsA(isA<PlatformException>()),
        );

        expect(await db.select(db.subscriptions).get(), hasLength(1));
        expect(await prefs.lastSyncedAt(), isNotNull);
      },
    );

    test(
      'hapus gagal → data dan status sinkron utuh, error diteruskan',
      () async {
        setTestSharedPreferences(statusPrefs());
        await repo.add(monthly('Netflix'));

        await expectLater(
          data(store: _ThrowingDeleteStore(repo)).erase(),
          throwsStateError,
        );

        expect(await db.select(db.subscriptions).get(), hasLength(1));
        expect(await prefs.lastSyncedAt(), isNotNull);
      },
    );

    test('berjalan di antrean pengingat: penjadwalan yang sedang antre '
        'selesai dulu, lalu dibatalkan', () async {
      setTestSharedPreferences({});
      final gate = Completer<void>();
      final scheduling = queue.run(() async {
        await gate.future;
        await seedReminder();
      });

      final erasing = data().erase();
      gate.complete();
      await Future.wait([scheduling, erasing]);

      expect(notifications.scheduled, isEmpty);
    });
  });

  group('checkSignIn (SY-14)', () {
    test('belum ada last_user_id (data tahap 1) → boleh masuk', () async {
      setTestSharedPreferences({});
      await repo.add(monthly('Netflix'));

      expect(await data().checkSignIn(7), isA<SignInAllowed>());
    });

    test('akun yang sama → boleh masuk', () async {
      setTestSharedPreferences({SyncPrefs.lastUserIdKey: 7});
      await repo.add(monthly('Netflix'));

      expect(await data().checkSignIn(7), isA<SignInAllowed>());
    });

    test(
      'akun lain → data akun sebelumnya, dengan jumlah belum terkirim',
      () async {
        setTestSharedPreferences({SyncPrefs.lastUserIdKey: 7});
        await repo.add(monthly('Netflix'));
        await repo.add(monthly('Spotify'));

        final check = await data().checkSignIn(8);

        expect(check, isA<PreviousAccountData>());
        expect((check as PreviousAccountData).unsent, 2);
      },
    );

    test('akun lain dengan database kosong → tetap data akun sebelumnya '
        '(status sinkronnya harus dihapus)', () async {
      setTestSharedPreferences({SyncPrefs.lastUserIdKey: 7});

      final check = await data().checkSignIn(8);

      expect(check, isA<PreviousAccountData>());
      expect((check as PreviousAccountData).unsent, 0);
    });

    test('rememberOwner mencatat pemilik', () async {
      setTestSharedPreferences({});
      await data().rememberOwner(8);
      expect(await prefs.lastUserId(), 8);
    });
  });

  group('acceptRestored', () {
    test('HP dari B.3.5 yang sudah masuk (last_user_id belum ada) → diadopsi '
        'dan dicatat', () async {
      setTestSharedPreferences({});
      expect(await data().acceptRestored(7), isTrue);
      expect(await prefs.lastUserId(), 7);
    });

    test('pemilik sama → diterima', () async {
      setTestSharedPreferences({SyncPrefs.lastUserIdKey: 7});
      expect(await data().acceptRestored(7), isTrue);
    });

    test('pemilik lain → ditolak, last_user_id tidak berubah', () async {
      setTestSharedPreferences({SyncPrefs.lastUserIdKey: 7});
      expect(await data().acceptRestored(8), isFalse);
      expect(await prefs.lastUserId(), 7);
    });
  });
}
