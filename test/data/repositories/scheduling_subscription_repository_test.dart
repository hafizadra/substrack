import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/repositories/scheduling_subscription_repository.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/utils/serial_task_queue.dart';

import '../../fakes/fake_notification_service.dart';
import '../../fakes/fake_subscription_repository.dart';

void main() {
  // Pukul 08.00, supaya pengingat 09.00 hari ini belum lewat.
  final now = DateTime(2026, 11, 17, 8);

  late FakeSubscriptionRepository inner;
  late FakeNotificationService notifications;
  late SchedulingSubscriptionRepository repo;

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    inner = FakeSubscriptionRepository();
    notifications = FakeNotificationService();
    repo = SchedulingSubscriptionRepository(
      inner,
      notifications,
      queue: SerialTaskQueue(),
      clock: () => now,
    );
  });

  tearDown(() => inner.close());

  /// Langganan baru (tanpa id) untuk [SchedulingSubscriptionRepository.add].
  Subscription unsaved(Subscription subscription) =>
      subscription.copyWith(id: () => null);

  Subscription trial({int id = 1}) => testSubscription(
    id: id,
    name: 'Netflix',
    status: SubscriptionStatus.trial,
    nextPaymentDate: DateTime.utc(2026, 11, 25),
    trialStartDate: DateTime.utc(2026, 11, 1),
    trialEndDate: DateTime.utc(2026, 11, 25),
    priceIdr: 65000,
    priceAfterTrialIdr: 65000,
  );

  group('add', () {
    test(
      'ACTIVE: satu pengingat tagihan H-3 berisi nama dan nominal',
      () async {
        // US-04 AC1, BR-04: tagihan 20 Nov, pengingat 3 hari sebelum.
        final saved = await repo.add(unsaved(testSubscription()));

        expect(saved.id, 1);
        expect(notifications.scheduled.keys, [10]);
        final reminder = notifications.scheduled[10]!;
        expect(reminder.date, DateTime.utc(2026, 11, 17));
        expect(reminder.title, 'Tagihan Spotify 3 hari lagi');
        expect(reminder.body, 'Rp54.990 akan ditagih pada 20 Nov 2026.');
      },
    );

    test('pengingat mati: tidak ada jadwal', () async {
      // US-04 AC2, BR-04.
      await repo.add(
        unsaved(testSubscription().copyWith(reminderDaysBefore: () => null)),
      );

      expect(notifications.scheduled, isEmpty);
    });

    test('waktu pengingat sudah lewat: tidak dijadwalkan', () async {
      // BR-04: tagihan 18 Nov, pengingat H-3 = 15 Nov sudah lewat.
      await repo.add(
        unsaved(testSubscription(nextPaymentDate: DateTime.utc(2026, 11, 18))),
      );

      expect(notifications.scheduled, isEmpty);
    });

    test('TRIAL: H-2 dan H-0 dengan harga setelah trial', () async {
      // US-12 AC2, BR-06.
      await repo.add(unsaved(trial()));

      expect(notifications.scheduled.keys, unorderedEquals([11, 12]));
      expect(notifications.scheduled[11]!.date, DateTime.utc(2026, 11, 23));
      expect(notifications.scheduled[12]!.date, DateTime.utc(2026, 11, 25));
      expect(
        notifications.scheduled[12]!.body,
        'Batalkan hari ini bila tidak ingin ditagih Rp65.000 / bulan.',
      );
    });

    test('TRIAL dengan pengingat tagihan mati tetap diingatkan', () async {
      // BR-06: reminderDaysBefore hanya mengatur pengingat ACTIVE.
      await repo.add(unsaved(trial().copyWith(reminderDaysBefore: () => null)));

      expect(notifications.scheduled.keys, unorderedEquals([11, 12]));
    });

    test('gagal menjadwalkan: langganan tetap tersimpan', () async {
      // Tugas 6.2: penyimpanan tidak bergantung pada notifikasi.
      notifications.scheduleError = PlatformException(code: 'error');

      final saved = await repo.add(unsaved(testSubscription()));

      expect(saved.id, 1);
      expect(inner.added, [saved]);
      expect(notifications.scheduled, isEmpty);
    });

    test('database gagal: error diteruskan, tidak ada jadwal', () async {
      inner.addError = StateError('database');

      await expectLater(
        repo.add(unsaved(testSubscription())),
        throwsStateError,
      );
      expect(notifications.scheduled, isEmpty);
      expect(notifications.cancelledIds, isEmpty);
    });
  });

  group('update', () {
    test('tanggal diubah: jadwal diganti dengan ID yang sama', () async {
      // US-05 AC4, BR-05.
      await repo.add(unsaved(testSubscription()));

      await repo.update(
        testSubscription(nextPaymentDate: DateTime.utc(2026, 12, 1)),
      );

      expect(notifications.scheduled.keys, [10]);
      expect(notifications.scheduled[10]!.date, DateTime.utc(2026, 11, 28));
    });

    test('siklus diubah: jadwal diganti dengan ID yang sama', () async {
      // US-05 AC4, BR-05. Bulanan ditagih 20 Nov (pengingat 17 Nov) menjadi
      // mingguan ditagih 24 Nov; BR-13 memaksa tanggal dipilih ulang.
      await repo.add(unsaved(testSubscription()));
      expect(notifications.scheduled[10]!.date, DateTime.utc(2026, 11, 17));

      await repo.update(
        testSubscription(
          billingPeriod: BillingPeriod.weekly,
          nextPaymentDate: DateTime.utc(2026, 11, 24),
        ),
      );

      expect(notifications.scheduled.keys, [10]);
      expect(notifications.scheduled[10]!.date, DateTime.utc(2026, 11, 21));
      expect(notifications.cancelledIds, contains(10));
    });

    test('jarak pengingat diubah: mengikuti pengaturan baru', () async {
      // US-04 AC2, BR-04.
      await repo.add(unsaved(testSubscription()));

      await repo.update(
        testSubscription().copyWith(reminderDaysBefore: () => 1),
      );

      expect(notifications.scheduled[10]!.date, DateTime.utc(2026, 11, 19));
      expect(notifications.scheduled[10]!.title, 'Tagihan Spotify besok');
    });

    test('pengingat dimatikan: jadwal lama dibatalkan', () async {
      // US-04 AC2.
      await repo.add(unsaved(testSubscription()));

      await repo.update(
        testSubscription().copyWith(reminderDaysBefore: () => null),
      );

      expect(notifications.scheduled, isEmpty);
    });

    test('batal trial: kedua pengingat trial dibatalkan', () async {
      // US-12 AC4, BR-06, BR-10.
      await repo.add(unsaved(trial()));

      await repo.update(trial().copyWith(status: SubscriptionStatus.cancelled));

      expect(notifications.scheduled, isEmpty);
      expect(notifications.cancelledIds, containsAll([11, 12]));
    });

    test('konversi trial: pengingat trial diganti pengingat tagihan', () async {
      // BR-06: TRIAL → ACTIVE lewat rutinitas harian.
      await repo.add(unsaved(trial()));

      await repo.update(
        trial().copyWith(
          status: SubscriptionStatus.active,
          nextPaymentDate: DateTime.utc(2026, 12, 25),
          isConverted: true,
        ),
      );

      expect(notifications.scheduled.keys, [10]);
      expect(notifications.scheduled[10]!.date, DateTime.utc(2026, 12, 22));
    });

    for (final status in [
      SubscriptionStatus.paused,
      SubscriptionStatus.cancelled,
      SubscriptionStatus.expired,
    ]) {
      test('${status.name}: pengingat tagihan dibatalkan', () async {
        // US-04 AC3, BR-02.
        await repo.add(unsaved(testSubscription()));

        await repo.update(testSubscription(status: status));

        expect(notifications.scheduled, isEmpty);
      });
    }

    test('data tidak valid: jadwal lama dibatalkan, simpan berhasil', () async {
      // BR-04: 7 hari tidak boleh untuk WEEKLY; planner melempar
      // ArgumentError, ditangkap dan dicatat.
      await repo.add(unsaved(testSubscription()));
      final broken = testSubscription().copyWith(
        billingPeriod: BillingPeriod.weekly,
        reminderDaysBefore: () => 7,
      );

      final saved = await repo.update(broken);

      expect(saved, broken);
      expect(notifications.scheduled, isEmpty);
    });

    test('gagal menjadwalkan: perubahan tetap tersimpan', () async {
      // Tugas 6.2: penyimpanan tidak bergantung pada notifikasi.
      notifications.scheduleError = PlatformException(code: 'error');
      final changed = testSubscription(priceIdr: 59990);

      final saved = await repo.update(changed);

      expect(saved, changed);
      expect(inner.updated, [changed]);
    });
  });

  group('delete', () {
    test('membatalkan semua slot notifikasi langganan itu', () async {
      // US-05 AC2, BR-10.
      await repo.add(unsaved(trial()));

      await repo.delete(1);

      expect(inner.deletedIds, [1]);
      expect(notifications.scheduled, isEmpty);
      expect(notifications.cancelledIds, containsAll([10, 11, 12]));
    });

    test('langganan lain tidak tersentuh', () async {
      // BR-05: ID notifikasi tetap per langganan.
      await repo.add(unsaved(testSubscription()));
      await repo.add(unsaved(testSubscription()));

      await repo.delete(1);

      expect(notifications.scheduled.keys, [20]);
    });

    test('database gagal menghapus: jadwal tidak dibatalkan', () async {
      await repo.add(unsaved(testSubscription()));
      notifications.cancelledIds.clear();
      inner.deleteError = StateError('database');

      await expectLater(repo.delete(1), throwsStateError);
      expect(notifications.cancelledIds, isEmpty);
      expect(notifications.scheduled.keys, [10]);
    });
  });

  group('batas waktu menunggu jadwal', () {
    late SchedulingSubscriptionRepository impatient;
    late Completer<void> gate;

    setUp(() {
      impatient = SchedulingSubscriptionRepository(
        inner,
        notifications,
        queue: SerialTaskQueue(),
        clock: () => now,
        scheduleTimeout: const Duration(milliseconds: 50),
      );
      gate = Completer<void>();
      notifications.scheduleGate = gate;
    });

    test(
      'plugin menggantung: add tetap selesai dengan data tersimpan',
      () async {
        final saved = await impatient.add(unsaved(testSubscription()));

        expect(saved.id, 1);
        expect(inner.added, hasLength(1));
        expect(notifications.scheduled, isEmpty);
      },
    );

    test('tugas yang ditinggal tetap selesai di antrean', () async {
      await impatient.add(unsaved(testSubscription()));

      gate.complete();
      await pumpEventQueue();

      expect(notifications.scheduled.keys, [10]);
    });

    test('tugas berikutnya tetap menunggu tugas yang ditinggal', () async {
      await impatient.add(unsaved(testSubscription()));
      await impatient.add(unsaved(testSubscription(name: 'Netflix')));
      // Langganan 2 belum disentuh: tugasnya masih di belakang tugas 1.
      expect(notifications.cancelledIds, [10, 11, 12]);

      gate.complete();
      await pumpEventQueue();

      expect(notifications.scheduled.keys, [10, 20]);
      expect(
        notifications.cancelledIds.indexOf(20),
        greaterThan(notifications.cancelledIds.lastIndexOf(10)),
      );
    });

    test('delete tetap selesai walau plugin menggantung', () async {
      await impatient.add(unsaved(testSubscription()));
      gate.complete();
      await pumpEventQueue();
      final hung = Completer<void>();
      notifications.scheduleGate = hung;
      // cancel tidak memakai gate, jadi tahan lewat tugas add yang menggantung.
      await impatient.add(unsaved(testSubscription(name: 'Netflix')));

      await impatient.delete(1);

      expect(inner.deletedIds, [1]);
      expect(notifications.scheduled.keys, [10]);

      hung.complete();
      await pumpEventQueue();
      expect(notifications.scheduled.keys, [20]);
    });
  });
}
