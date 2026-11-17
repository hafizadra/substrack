import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/repositories/scheduling_subscription_repository.dart';
import 'package:subscription_tracker/data/services/subscription_maintenance_service.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/utils/serial_task_queue.dart';

import '../../fakes/fake_notification_service.dart';
import '../../fakes/fake_subscription_repository.dart';
import '../../fakes/in_memory_subscription_repository.dart';

void main() {
  // Pukul 08.00, supaya pengingat 09.00 hari ini belum lewat.
  var now = DateTime(2026, 11, 17, 8);

  late InMemorySubscriptionRepository repo;
  late FakeNotificationService notifications;
  late SerialTaskQueue queue;
  late SubscriptionMaintenanceService service;

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    now = DateTime(2026, 11, 17, 8);
    repo = InMemorySubscriptionRepository();
    notifications = FakeNotificationService();
    queue = SerialTaskQueue();
    service = SubscriptionMaintenanceService(
      repo,
      notifications,
      queue: queue,
      clock: () => now,
    );
  });

  /// Menjalankan rutinitas untuk [today] dengan isi database [subscriptions].
  Future<({int updated, int skipped})> run(
    DateTime today,
    List<Subscription> subscriptions,
  ) {
    repo.seed(subscriptions);
    return service.run(today: today);
  }

  /// Notifikasi terjadwal yang sudah ada sebelum test, misalnya dari 6.2a.
  void preschedule(int id, DateTime date) => notifications.scheduled[id] = (
    id: id,
    date: date,
    title: 'lama',
    body: 'lama',
  );

  Subscription trial({int id = 1, required DateTime endDate}) =>
      testSubscription(
        id: id,
        name: 'Netflix',
        priceIdr: 65000,
        nextPaymentDate: endDate,
        status: SubscriptionStatus.trial,
        trialStartDate: DateTime.utc(2026, 11, 1),
        trialEndDate: endDate,
        priceAfterTrialIdr: 65000,
      );

  group('konversi trial (BR-06)', () {
    test('trial yang sudah berakhir disimpan sebagai ACTIVE', () async {
      final result = await run(DateTime.utc(2026, 11, 18), [
        trial(endDate: DateTime.utc(2026, 11, 17)),
      ]);

      expect(result, (updated: 1, skipped: 0));
      final saved = repo.updated.single;
      expect(saved.status, SubscriptionStatus.active);
      expect(saved.priceIdr, 65000);
      expect(saved.isConverted, isTrue);
      expect(saved.statusChangedAt, DateTime.utc(2026, 11, 18));
      // trialEndDate 17 Nov lalu roll-forward bulanan (BR-03).
      expect(saved.nextPaymentDate, DateTime.utc(2026, 12, 17));
    });

    test('trial yang berakhir hari ini belum dikonversi', () async {
      final result = await run(DateTime.utc(2026, 11, 17), [
        trial(endDate: DateTime.utc(2026, 11, 17)),
      ]);

      expect(result, (updated: 0, skipped: 0));
      expect(repo.updated, isEmpty);
    });
  });

  group('roll-forward (BR-03)', () {
    test('ACTIVE yang tanggal tagihannya lewat dimajukan', () async {
      // BR-03 (TC-21): billingDay 31, 31 Jan → 28 Feb → 31 Mar.
      final result = await run(DateTime.utc(2027, 3, 1), [
        testSubscription(nextPaymentDate: DateTime.utc(2027, 1, 31)),
      ]);

      expect(result, (updated: 1, skipped: 0));
      expect(repo.updated.single.nextPaymentDate, DateTime.utc(2027, 3, 31));
    });

    test('hanya langganan yang berubah yang disimpan ulang', () async {
      final today = DateTime.utc(2026, 11, 17);
      final past = DateTime.utc(2026, 11, 10);
      final result = await run(today, [
        testSubscription(id: 1, nextPaymentDate: past),
        // Tagihan tepat hari ini tidak dimajukan.
        testSubscription(id: 2, nextPaymentDate: today),
        testSubscription(id: 3, nextPaymentDate: DateTime.utc(2026, 12, 1)),
        // BR-02: status tidak aktif tidak ditagih, jadi tidak dimajukan.
        for (final (i, status) in [
          SubscriptionStatus.paused,
          SubscriptionStatus.cancelled,
          SubscriptionStatus.expired,
        ].indexed)
          testSubscription(id: 4 + i, nextPaymentDate: past, status: status),
      ]);

      expect(result, (updated: 1, skipped: 0));
      expect(repo.updated.map((s) => s.id), [1]);
    });
  });

  group('data rusak', () {
    test('dilewati tanpa menghentikan langganan lain', () async {
      final ended = DateTime.utc(2026, 11, 10);
      final result = await run(DateTime.utc(2026, 11, 17), [
        trial(id: 1, endDate: ended),
        // TRIAL tanpa trialEndDate (BR-06) dan billingDay di luar 1–31
        // (BR-03) melempar ArgumentError di logika domain.
        trial(id: 2, endDate: ended).copyWith(trialEndDate: () => null),
        testSubscription(id: 3, nextPaymentDate: ended).copyWith(billingDay: 0),
        testSubscription(id: 4, nextPaymentDate: ended),
      ]);

      expect(result, (updated: 2, skipped: 2));
      expect(repo.updated.map((s) => s.id), [1, 4]);
    });
  });

  group('jadwal ulang sesudah konversi dan roll-forward', () {
    test('trial yang dikonversi mendapat pengingat tagihan (BR-06)', () async {
      // Konversi lebih dulu: jadwal dihitung dari data ACTIVE, jadi yang
      // terjadwal slot tagihan (10), bukan slot trial (11, 12).
      now = DateTime(2026, 11, 18, 8);
      await run(DateTime.utc(2026, 11, 18), [
        trial(endDate: DateTime.utc(2026, 11, 17)),
      ]);

      expect(notifications.scheduled.keys, [10]);
      // Tagihan 17 Des (BR-03), pengingat H-3 (BR-04).
      expect(notifications.scheduled[10]?.date, DateTime.utc(2026, 12, 14));
    });

    test(
      'ACTIVE yang dimajukan dijadwalkan untuk siklus baru (BR-05)',
      () async {
        await run(DateTime.utc(2026, 11, 17), [
          testSubscription(nextPaymentDate: DateTime.utc(2026, 11, 10)),
        ]);

        expect(notifications.scheduled[10]?.date, DateTime.utc(2026, 12, 7));
      },
    );
  });

  group('rescheduleAll', () {
    // Langganan ke-i ditagih i hari setelah 1 Des, pengingat H-1.
    List<Subscription> manySubscriptions(int count) => [
      for (var i = 1; i <= count; i++)
        testSubscription(
          id: i,
          nextPaymentDate: DateTime.utc(2026, 12, 1 + i),
        ).copyWith(reminderDaysBefore: () => 1),
    ];

    test('lebih dari 64: hanya 64 terdekat dijadwalkan (BR-11)', () async {
      repo.seed(manySubscriptions(70));
      // Jadwal dari 6.2a untuk langganan ke-70 (di luar batas) dibatalkan.
      preschedule(700, DateTime.utc(2027, 1, 9));

      final result = await service.rescheduleAll();

      expect(result, (scheduled: 64, skipped: 0, failed: 0));
      expect(notifications.scheduled.keys.toSet(), {
        for (var i = 1; i <= 64; i++) i * 10,
      });
    });

    test('jadwal basi dibatalkan, notifikasi uji tidak disentuh', () async {
      repo.seed([
        testSubscription(id: 1, status: SubscriptionStatus.paused),
        testSubscription(id: 2),
      ]);
      // Sisa jadwal langganan 1 sebelum di-pause, dan langganan 3 yang
      // sudah tidak ada.
      preschedule(10, DateTime.utc(2026, 11, 17));
      preschedule(30, DateTime.utc(2026, 11, 17));
      preschedule(1, DateTime.utc(2026, 11, 17));

      await service.rescheduleAll();

      expect(notifications.scheduled.keys.toSet(), {1, 20});
      expect(notifications.cancelledIds, containsAll([10, 30]));
      expect(notifications.cancelledIds, isNot(contains(1)));
    });

    test('jadwal yang sudah benar tetap ada', () async {
      repo.seed([testSubscription()]);
      await service.rescheduleAll();

      final result = await service.rescheduleAll();

      expect(result, (scheduled: 1, skipped: 0, failed: 0));
      expect(notifications.scheduled[10]?.date, DateTime.utc(2026, 11, 17));
    });

    test('data rusak dilewati tanpa menghentikan langganan lain', () async {
      repo.seed([
        // BR-04: H-7 tidak boleh untuk siklus mingguan.
        testSubscription(
          id: 1,
          billingPeriod: BillingPeriod.weekly,
        ).copyWith(reminderDaysBefore: () => 7),
        testSubscription(id: 2),
      ]);

      final result = await service.rescheduleAll();

      expect(result, (scheduled: 1, skipped: 1, failed: 0));
      expect(notifications.scheduled.keys, [20]);
    });

    test('satu pengingat gagal dijadwalkan, yang lain tetap', () async {
      repo.seed(manySubscriptions(3));
      notifications.failingIds.add(20);

      final result = await service.rescheduleAll();

      expect(result, (scheduled: 2, skipped: 0, failed: 1));
      expect(notifications.scheduled.keys.toSet(), {10, 30});
    });

    test('daftar jadwal tidak terbaca: tetap menjadwalkan', () async {
      repo.seed([testSubscription()]);
      notifications.pendingError = Exception('plugin');

      final result = await service.rescheduleAll();

      expect(result, (scheduled: 1, skipped: 0, failed: 0));
      expect(notifications.scheduled.keys, [10]);
    });

    test(
      'izin belum ada: tetap menjadwalkan tanpa meminta izin (BR-07)',
      () async {
        notifications.permissionGranted = false;
        repo.seed([testSubscription()]);

        await service.rescheduleAll();

        expect(notifications.scheduled.keys, [10]);
        expect(notifications.permissionRequests, 0);
      },
    );
  });

  group('antrean bersama dengan repository', () {
    late SchedulingSubscriptionRepository scheduling;
    late Completer<void> gate;

    setUp(() {
      scheduling = SchedulingSubscriptionRepository(
        repo,
        notifications,
        queue: queue,
        clock: () => now,
      );
      gate = Completer<void>();
    });

    /// Memulai rescheduleAll dan menahannya setelah data dibaca, tepat
    /// sebelum membaca daftar jadwal.
    Future<void> startHeldReschedule() async {
      notifications.pendingGate = gate;
      final result = service.rescheduleAll();
      await pumpEventQueue();
      expect(repo.watchAllCount, 1, reason: 'snapshot sudah dibaca');
      return result.then((_) {});
    }

    test(
      'add saat rescheduleAll berjalan: pengingat baru tidak hilang',
      () async {
        repo.seed([testSubscription(id: 1)]);
        final resync = startHeldReschedule();
        await pumpEventQueue();

        final adding = scheduling.add(
          testSubscription(name: 'Netflix').copyWith(id: () => null),
        );
        await pumpEventQueue();
        // Data sudah tersimpan, tetapi jadwalnya menunggu antrean.
        expect(repo.items, hasLength(2));
        expect(notifications.scheduled.containsKey(20), isFalse);

        gate.complete();
        await resync;
        await adding;

        expect(notifications.scheduled.keys.toSet(), {10, 20});
      },
    );

    test('update mematikan pengingat saat rescheduleAll berjalan', () async {
      final original = testSubscription(id: 1);
      repo.seed([original]);
      final resync = startHeldReschedule();
      await pumpEventQueue();

      final updating = scheduling.update(
        original.copyWith(reminderDaysBefore: () => null),
      );
      gate.complete();
      await resync;
      await updating;

      // Tanpa antrean, rescheduleAll menjadwalkan ulang data lama.
      expect(notifications.scheduled, isEmpty);
    });

    test(
      'delete saat rescheduleAll berjalan: tidak ada jadwal sisa (BR-10)',
      () async {
        repo.seed([testSubscription(id: 1)]);
        final resync = startHeldReschedule();
        await pumpEventQueue();

        final deleting = scheduling.delete(1);
        gate.complete();
        await resync;
        await deleting;

        expect(notifications.scheduled, isEmpty);
      },
    );
  });
}
