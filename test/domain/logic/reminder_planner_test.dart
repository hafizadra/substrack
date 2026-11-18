import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/logic/reminder_planner.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

Subscription _sub({
  int? id = 1,
  required DateTime nextPaymentDate,
  BillingPeriod period = BillingPeriod.monthly,
  SubscriptionStatus status = SubscriptionStatus.active,
  int? reminderDaysBefore = 3,
  int priceIdr = 54990,
}) => Subscription(
  id: id,
  name: 'Layanan',
  priceIdr: priceIdr,
  billingPeriod: period,
  billingDay: nextPaymentDate.day,
  billingMonth: period == BillingPeriod.yearly ? nextPaymentDate.month : null,
  nextPaymentDate: nextPaymentDate,
  status: status,
  statusChangedAt: DateTime.utc(2026, 11, 1),
  reminderDaysBefore: reminderDaysBefore,
  createdAt: DateTime(2026, 11, 1, 10),
  updatedAt: DateTime(2026, 11, 1, 10),
);

Subscription _trial({
  int? id = 1,
  required DateTime trialEndDate,
  int? priceAfterTrialIdr = 65000,
  int? reminderDaysBefore = 3,
}) => Subscription(
  id: id,
  name: 'Trial',
  priceIdr: 0,
  billingPeriod: BillingPeriod.monthly,
  billingDay: trialEndDate.day,
  nextPaymentDate: trialEndDate,
  status: SubscriptionStatus.trial,
  statusChangedAt: DateTime.utc(2026, 11, 1),
  reminderDaysBefore: reminderDaysBefore,
  trialStartDate: DateTime.utc(2026, 11, 1),
  trialEndDate: trialEndDate,
  priceAfterTrialIdr: priceAfterTrialIdr,
  createdAt: DateTime(2026, 11, 1, 10),
  updatedAt: DateTime(2026, 11, 1, 10),
);

/// Waktu lokal "sekarang" yang dipakai sebagian besar test.
final _now = DateTime(2026, 12, 1, 10);

void main() {
  group('isValidReminderDays', () {
    test('null (mati), 1, 3, 7 valid untuk siklus bulanan ke atas', () {
      // BR-04: pilihan 1, 3, 7, atau mati.
      for (final period in [
        BillingPeriod.monthly,
        BillingPeriod.quarterly,
        BillingPeriod.yearly,
      ]) {
        for (final days in [null, 1, 3, 7]) {
          expect(
            ReminderPlanner.isValidReminderDays(days, period),
            isTrue,
            reason: '$days hari, ${period.name}',
          );
        }
      }
    });

    test('mingguan menolak 7 hari', () {
      // BR-04 (adaptasi TC-17): hari harus lebih kecil dari panjang siklus.
      const weekly = BillingPeriod.weekly;
      expect(ReminderPlanner.isValidReminderDays(null, weekly), isTrue);
      expect(ReminderPlanner.isValidReminderDays(1, weekly), isTrue);
      expect(ReminderPlanner.isValidReminderDays(3, weekly), isTrue);
      expect(ReminderPlanner.isValidReminderDays(7, weekly), isFalse);
    });

    test('nilai di luar pilihan ditolak', () {
      // BR-04: hanya 1, 3, 7.
      for (final days in [0, 2, 5, 14, -1]) {
        expect(
          ReminderPlanner.isValidReminderDays(days, BillingPeriod.yearly),
          isFalse,
          reason: '$days hari',
        );
      }
    });
  });

  group('adjustReminderDays', () {
    // BR-04 (adaptasi TC-17): 7 tidak boleh untuk mingguan, jadi diturunkan
    // ke pilihan valid terbesar yang lebih kecil.
    test('7 untuk mingguan menjadi 3', () {
      expect(ReminderPlanner.adjustReminderDays(7, BillingPeriod.weekly), 3);
    });

    // BR-04: nilai yang sudah valid, termasuk mati, tidak diubah.
    test('nilai yang valid tidak diubah', () {
      for (final period in BillingPeriod.values) {
        for (final days in [null, 1, 3]) {
          expect(
            ReminderPlanner.adjustReminderDays(days, period),
            days,
            reason: '$days hari, ${period.name}',
          );
        }
      }
      for (final period in [
        BillingPeriod.monthly,
        BillingPeriod.quarterly,
        BillingPeriod.yearly,
      ]) {
        expect(ReminderPlanner.adjustReminderDays(7, period), 7);
      }
    });

    // BR-04: nilai di luar pilihan diturunkan; tidak ada yang lebih kecil
    // → mati.
    test('nilai di luar pilihan diturunkan, atau mati bila tidak ada', () {
      expect(ReminderPlanner.adjustReminderDays(5, BillingPeriod.monthly), 3);
      expect(ReminderPlanner.adjustReminderDays(14, BillingPeriod.weekly), 3);
      expect(
        ReminderPlanner.adjustReminderDays(0, BillingPeriod.monthly),
        isNull,
      );
    });
  });

  group('hasReminders', () {
    final date = DateTime.utc(2026, 12, 10);

    test('ACTIVE: ikut pengaturan pengingat tagihan', () {
      // BR-04: null = pengingat tagihan mati.
      expect(ReminderPlanner.hasReminders(_sub(nextPaymentDate: date)), isTrue);
      expect(
        ReminderPlanner.hasReminders(
          _sub(nextPaymentDate: date, reminderDaysBefore: null),
        ),
        isFalse,
      );
    });

    test('TRIAL selalu punya pengingat, walaupun pengingat tagihan mati', () {
      // BR-06: H-2 dan H-0 tidak bergantung pada reminderDaysBefore.
      expect(ReminderPlanner.hasReminders(_trial(trialEndDate: date)), isTrue);
      expect(
        ReminderPlanner.hasReminders(
          _trial(trialEndDate: date, reminderDaysBefore: null),
        ),
        isTrue,
      );
    });

    test('PAUSED, CANCELLED, EXPIRED tidak pernah, walaupun hari terisi', () {
      // US-04 AC3, BR-02.
      for (final status in [
        SubscriptionStatus.paused,
        SubscriptionStatus.cancelled,
        SubscriptionStatus.expired,
      ]) {
        expect(
          ReminderPlanner.hasReminders(
            _sub(nextPaymentDate: date, status: status),
          ),
          isFalse,
          reason: status.name,
        );
      }
    });

    test('langganan baru tanpa id tetap bisa dicek', () {
      // Dipakai form sebelum add (BR-07).
      expect(
        ReminderPlanner.hasReminders(_sub(id: null, nextPaymentDate: date)),
        isTrue,
      );
    });
  });

  group('planFor — tagihan ACTIVE', () {
    test('H-3 bawaan pada pukul 09.00, nominal = priceIdr', () {
      // BR-04, US-04 AC1.
      final plan = ReminderPlanner.planFor(
        _sub(id: 4, nextPaymentDate: DateTime.utc(2026, 12, 12)),
        now: _now,
      );
      expect(plan, [
        PlannedReminder(
          subscriptionId: 4,
          slot: ReminderSlot.billing,
          date: DateTime.utc(2026, 12, 9),
          amountIdr: 54990,
        ),
      ]);
      expect(plan.single.notificationId, 40);
    });

    test('H-1 dan H-7 mengikuti reminderDaysBefore', () {
      // BR-04, US-04 AC2.
      final due = DateTime.utc(2026, 12, 12);
      expect(
        ReminderPlanner.planFor(
          _sub(nextPaymentDate: due, reminderDaysBefore: 1),
          now: _now,
        ).single.date,
        DateTime.utc(2026, 12, 11),
      );
      expect(
        ReminderPlanner.planFor(
          _sub(nextPaymentDate: due, reminderDaysBefore: 7),
          now: _now,
        ).single.date,
        DateTime.utc(2026, 12, 5),
      );
    });

    test('pengingat mati → kosong', () {
      // BR-04, US-04 AC2.
      expect(
        ReminderPlanner.planFor(
          _sub(
            nextPaymentDate: DateTime.utc(2026, 12, 12),
            reminderDaysBefore: null,
          ),
          now: _now,
        ),
        isEmpty,
      );
    });

    test('dibuat 1 hari sebelum tagihan dengan H-3 → tidak dijadwalkan', () {
      // BR-04: waktu pengingat sudah lewat, jangan jadwalkan siklus ini.
      expect(
        ReminderPlanner.planFor(
          _sub(nextPaymentDate: DateTime.utc(2026, 12, 2)),
          now: _now,
        ),
        isEmpty,
      );
    });

    test('hari pengingat: 08.59 masih dijadwalkan, 09.00 sudah lewat', () {
      // BR-04: batas tepat jam 09.00.
      final sub = _sub(nextPaymentDate: DateTime.utc(2026, 12, 4));
      expect(
        ReminderPlanner.planFor(sub, now: DateTime(2026, 12, 1, 8, 59)),
        hasLength(1),
      );
      expect(
        ReminderPlanner.planFor(sub, now: DateTime(2026, 12, 1, 9)),
        isEmpty,
      );
    });

    test('pengurangan hari melewati batas bulan dan tahun', () {
      // BR-04: 1 Mar 2028 − 3 = 27 Feb (kabisat 29 hari); 2 Jan − 3 = 30 Des.
      expect(
        ReminderPlanner.planFor(
          _sub(nextPaymentDate: DateTime.utc(2028, 3, 1)),
          now: _now,
        ).single.date,
        DateTime.utc(2028, 2, 27),
      );
      expect(
        ReminderPlanner.planFor(
          _sub(nextPaymentDate: DateTime.utc(2027, 1, 2)),
          now: _now,
        ).single.date,
        DateTime.utc(2026, 12, 30),
      );
    });

    test('hanya satu pengingat tagihan per langganan', () {
      // BR-05: hanya siklus terdekat; mingguan tidak menjadwalkan minggu depan.
      expect(
        ReminderPlanner.planFor(
          _sub(
            nextPaymentDate: DateTime.utc(2026, 12, 5),
            period: BillingPeriod.weekly,
            reminderDaysBefore: 1,
          ),
          now: _now,
        ),
        hasLength(1),
      );
    });

    test('PAUSED, CANCELLED, EXPIRED tidak diingatkan', () {
      // BR-02, US-04 AC3.
      for (final status in [
        SubscriptionStatus.paused,
        SubscriptionStatus.cancelled,
        SubscriptionStatus.expired,
      ]) {
        expect(
          ReminderPlanner.planFor(
            _sub(nextPaymentDate: DateTime.utc(2026, 12, 12), status: status),
            now: _now,
          ),
          isEmpty,
          reason: status.name,
        );
      }
    });
  });

  group('planFor — TRIAL', () {
    test('H-2 dan H-0 dengan nominal setelah trial', () {
      // BR-06, US-12 AC2.
      final plan = ReminderPlanner.planFor(
        _trial(id: 7, trialEndDate: DateTime.utc(2026, 12, 10)),
        now: _now,
      );
      expect(plan, [
        PlannedReminder(
          subscriptionId: 7,
          slot: ReminderSlot.trialTwoDaysBefore,
          date: DateTime.utc(2026, 12, 8),
          amountIdr: 65000,
        ),
        PlannedReminder(
          subscriptionId: 7,
          slot: ReminderSlot.trialLastDay,
          date: DateTime.utc(2026, 12, 10),
          amountIdr: 65000,
        ),
      ]);
      expect(plan.map((r) => r.notificationId), [71, 72]);
    });

    test('tetap dijadwalkan walaupun reminderDaysBefore null', () {
      // BR-06: pengingat trial tidak bergantung pada reminderDaysBefore.
      expect(
        ReminderPlanner.planFor(
          _trial(
            trialEndDate: DateTime.utc(2026, 12, 10),
            reminderDaysBefore: null,
          ),
          now: _now,
        ),
        hasLength(2),
      );
    });

    test('H-2 sudah lewat → hanya H-0', () {
      // BR-04, BR-06.
      final plan = ReminderPlanner.planFor(
        _trial(trialEndDate: DateTime.utc(2026, 12, 2)),
        now: _now,
      );
      expect(plan.map((r) => r.slot), [ReminderSlot.trialLastDay]);
    });

    test('H-0 sudah lewat jam 09.00 → kosong', () {
      // BR-04, BR-06: konversi trial ditangani TrialResolver (1.5).
      expect(
        ReminderPlanner.planFor(
          _trial(trialEndDate: DateTime.utc(2026, 12, 1)),
          now: _now,
        ),
        isEmpty,
      );
    });
  });

  group('planAll', () {
    test('terdekat lebih dulu, lalu dipotong ke limit', () {
      // BR-11: jadwalkan yang paling dekat lebih dulu.
      final subs = [
        _sub(id: 1, nextPaymentDate: DateTime.utc(2026, 12, 20)),
        _sub(id: 2, nextPaymentDate: DateTime.utc(2026, 12, 6)),
        _trial(id: 3, trialEndDate: DateTime.utc(2026, 12, 12)),
      ];
      final plan = ReminderPlanner.planAll(subs, now: _now);
      expect(plan.map((r) => r.notificationId), [20, 31, 32, 10]);
      expect(plan.map((r) => r.date), [
        DateTime.utc(2026, 12, 3),
        DateTime.utc(2026, 12, 10),
        DateTime.utc(2026, 12, 12),
        DateTime.utc(2026, 12, 17),
      ]);

      final limited = ReminderPlanner.planAll(subs, now: _now, limit: 2);
      expect(limited.map((r) => r.notificationId), [20, 31]);
    });

    test('tanggal sama diurutkan menurut notificationId', () {
      // BR-11: urutan stabil.
      final due = DateTime.utc(2026, 12, 12);
      final plan = ReminderPlanner.planAll([
        _sub(id: 9, nextPaymentDate: due),
        _sub(id: 2, nextPaymentDate: due),
        _sub(id: 5, nextPaymentDate: due),
      ], now: _now);
      expect(plan.map((r) => r.subscriptionId), [2, 5, 9]);
    });

    test('batas bawaan 64', () {
      // BR-11: batas iOS, dipakai di semua platform.
      expect(ReminderPlanner.maxScheduled, 64);
      final subs = [
        for (var i = 1; i <= 70; i++)
          _sub(id: i, nextPaymentDate: DateTime.utc(2026, 12, 12)),
      ];
      final plan = ReminderPlanner.planAll(subs, now: _now);
      expect(plan, hasLength(64));
      expect(plan.last.subscriptionId, 64);
    });

    test('daftar kosong → kosong', () {
      expect(ReminderPlanner.planAll(const [], now: _now), isEmpty);
    });
  });

  group('data tidak valid', () {
    test('now berbentuk UTC ditolak', () {
      expect(
        () => ReminderPlanner.planFor(
          _sub(nextPaymentDate: DateTime.utc(2026, 12, 12)),
          now: DateTime.utc(2026, 12, 1, 10),
        ),
        throwsArgumentError,
      );
    });

    test('ACTIVE atau TRIAL tanpa id ditolak', () {
      // BR-05: ID notifikasi butuh id langganan.
      expect(
        () => ReminderPlanner.planFor(
          _sub(id: null, nextPaymentDate: DateTime.utc(2026, 12, 12)),
          now: _now,
        ),
        throwsArgumentError,
      );
      expect(
        () => ReminderPlanner.planFor(
          _trial(id: null, trialEndDate: DateTime.utc(2026, 12, 10)),
          now: _now,
        ),
        throwsArgumentError,
      );
    });

    test('hari pengingat tidak valid ditolak', () {
      // BR-04: mingguan dengan 7 hari, atau nilai di luar pilihan.
      expect(
        () => ReminderPlanner.planFor(
          _sub(
            nextPaymentDate: DateTime.utc(2026, 12, 12),
            period: BillingPeriod.weekly,
            reminderDaysBefore: 7,
          ),
          now: _now,
        ),
        throwsArgumentError,
      );
      expect(
        () => ReminderPlanner.planFor(
          _sub(
            nextPaymentDate: DateTime.utc(2026, 12, 12),
            reminderDaysBefore: 2,
          ),
          now: _now,
        ),
        throwsArgumentError,
      );
    });

    test('TRIAL tanpa priceAfterTrialIdr ditolak', () {
      // BR-06: trial menyimpan priceAfterTrial.
      expect(
        () => ReminderPlanner.planFor(
          _trial(
            trialEndDate: DateTime.utc(2026, 12, 10),
            priceAfterTrialIdr: null,
          ),
          now: _now,
        ),
        throwsArgumentError,
      );
    });

    test('limit negatif ditolak', () {
      expect(
        () => ReminderPlanner.planAll(const [], now: _now, limit: -1),
        throwsArgumentError,
      );
    });
  });
}
