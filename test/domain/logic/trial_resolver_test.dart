import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/logic/reminder_planner.dart';
import 'package:subscription_tracker/domain/logic/trial_resolver.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

/// Trial dengan `billingDay`/`billingMonth` sengaja tidak cocok dengan
/// `trialEndDate`, supaya test bisa memastikan anchor dihitung ulang.
Subscription _trial({
  required DateTime trialEndDate,
  BillingPeriod period = BillingPeriod.monthly,
  SubscriptionStatus status = SubscriptionStatus.trial,
  int? priceAfterTrialIdr = 65000,
  bool withEndDate = true,
}) => Subscription(
  id: 1,
  name: 'Trial',
  priceIdr: 0,
  billingPeriod: period,
  billingDay: 1,
  billingMonth: period == BillingPeriod.yearly ? 1 : null,
  nextPaymentDate: trialEndDate,
  status: status,
  statusChangedAt: DateTime.utc(2026, 11, 1),
  trialStartDate: DateTime.utc(2026, 11, 1),
  trialEndDate: withEndDate ? trialEndDate : null,
  priceAfterTrialIdr: priceAfterTrialIdr,
  createdAt: DateTime(2026, 11, 1, 10),
  updatedAt: DateTime(2026, 11, 1, 10),
);

void main() {
  group('isValidTrialPeriod', () {
    test('tanggal berakhir sebelum tanggal mulai ditolak', () {
      // US-12 AC5 (adaptasi TC-23).
      expect(
        TrialResolver.isValidTrialPeriod(
          DateTime.utc(2026, 12, 10),
          DateTime.utc(2026, 12, 9),
        ),
        isFalse,
      );
    });

    test('tanggal berakhir setelah tanggal mulai diterima', () {
      // US-12 AC5.
      expect(
        TrialResolver.isValidTrialPeriod(
          DateTime.utc(2026, 12, 1),
          DateTime.utc(2026, 12, 31),
        ),
        isTrue,
      );
    });

    test('tanggal mulai = tanggal berakhir (trial 1 hari) diterima', () {
      // US-12 AC5: hanya berakhir < mulai yang ditolak.
      expect(
        TrialResolver.isValidTrialPeriod(
          DateTime.utc(2026, 12, 1),
          DateTime.utc(2026, 12, 1),
        ),
        isTrue,
      );
    });

    test('tanggal yang bukan dateOnly melempar ArgumentError', () {
      expect(
        () => TrialResolver.isValidTrialPeriod(
          DateTime(2026, 12, 1),
          DateTime.utc(2026, 12, 2),
        ),
        throwsArgumentError,
      );
      expect(
        () => TrialResolver.isValidTrialPeriod(
          DateTime.utc(2026, 12, 1),
          DateTime.utc(2026, 12, 2, 9),
        ),
        throwsArgumentError,
      );
    });
  });

  group('convertIfEnded', () {
    test('tepat di hari terakhir trial belum dikonversi', () {
      // BR-06: konversi hanya bila hari ini > trialEndDate.
      final trial = _trial(trialEndDate: DateTime.utc(2026, 12, 10));
      expect(
        TrialResolver.convertIfEnded(trial, today: DateTime.utc(2026, 12, 10)),
        same(trial),
      );
    });

    test('sebelum trial berakhir dikembalikan apa adanya', () {
      // BR-06.
      final trial = _trial(trialEndDate: DateTime.utc(2026, 12, 10));
      expect(
        TrialResolver.convertIfEnded(trial, today: DateTime.utc(2026, 12, 1)),
        same(trial),
      );
    });

    test('status selain TRIAL dikembalikan apa adanya', () {
      // BR-06: hanya status TRIAL yang dikonversi.
      for (final status in [
        SubscriptionStatus.active,
        SubscriptionStatus.paused,
        SubscriptionStatus.cancelled,
        SubscriptionStatus.expired,
      ]) {
        final sub = _trial(
          trialEndDate: DateTime.utc(2026, 12, 10),
          status: status,
        );
        expect(
          TrialResolver.convertIfEnded(sub, today: DateTime.utc(2027, 1, 1)),
          same(sub),
          reason: status.name,
        );
      }
    });

    test('sehari setelah berakhir: semua field berubah sesuai BR-06', () {
      // BR-06 (adaptasi TC-24): ACTIVE, harga setelah trial, nextPaymentDate
      // dari trialEndDate lalu roll-forward, isConverted, statusChangedAt.
      final trial = _trial(trialEndDate: DateTime.utc(2026, 12, 10));
      final today = DateTime.utc(2026, 12, 11);

      final result = TrialResolver.convertIfEnded(trial, today: today);

      expect(
        result,
        trial.copyWith(
          status: SubscriptionStatus.active,
          priceIdr: 65000,
          billingDay: 10,
          nextPaymentDate: DateTime.utc(2027, 1, 10),
          isConverted: true,
          statusChangedAt: today,
        ),
      );
    });

    test('field trial tetap tersimpan dan updatedAt tidak diubah', () {
      // BR-06: field trial disimpan sebagai riwayat setelah konversi.
      final trial = _trial(trialEndDate: DateTime.utc(2026, 12, 10));
      final result = TrialResolver.convertIfEnded(
        trial,
        today: DateTime.utc(2026, 12, 11),
      );
      expect(result.trialStartDate, trial.trialStartDate);
      expect(result.trialEndDate, trial.trialEndDate);
      expect(result.priceAfterTrialIdr, trial.priceAfterTrialIdr);
      expect(result.updatedAt, trial.updatedAt);
    });

    test('lama tidak dibuka: roll-forward beberapa siklus, tidak terkunci', () {
      // BR-06 + BR-03: 31 Jan → 28 Feb → 31 Mar → 30 Apr ≥ 15 Apr.
      final trial = _trial(trialEndDate: DateTime.utc(2027, 1, 31));
      final result = TrialResolver.convertIfEnded(
        trial,
        today: DateTime.utc(2027, 4, 15),
      );
      expect(result.billingDay, 31);
      expect(result.nextPaymentDate, DateTime.utc(2027, 4, 30));
    });

    test('tahunan berakhir 29 Feb 2028 → anchor 29/2, tagihan 28 Feb 2029', () {
      // BR-06 + BR-03: billingMonth diisi untuk tahunan.
      final trial = _trial(
        trialEndDate: DateTime.utc(2028, 2, 29),
        period: BillingPeriod.yearly,
      );
      final result = TrialResolver.convertIfEnded(
        trial,
        today: DateTime.utc(2028, 3, 1),
      );
      expect(result.billingDay, 29);
      expect(result.billingMonth, 2);
      expect(result.nextPaymentDate, DateTime.utc(2029, 2, 28));
    });

    test('mingguan maju 7 hari dan billingMonth kosong', () {
      // BR-06 + BR-03.
      final trial = _trial(
        trialEndDate: DateTime.utc(2026, 12, 1),
        period: BillingPeriod.weekly,
      );
      final result = TrialResolver.convertIfEnded(
        trial,
        today: DateTime.utc(2026, 12, 2),
      );
      expect(result.billingMonth, isNull);
      expect(result.nextPaymentDate, DateTime.utc(2026, 12, 8));
    });

    test('TRIAL tanpa trialEndDate melempar ArgumentError', () {
      // BR-06: TRIAL wajib menyimpan trialEndDate.
      final trial = _trial(
        trialEndDate: DateTime.utc(2026, 12, 10),
        withEndDate: false,
      );
      expect(
        () => TrialResolver.convertIfEnded(
          trial,
          today: DateTime.utc(2026, 12, 11),
        ),
        throwsArgumentError,
      );
    });

    test('TRIAL tanpa priceAfterTrialIdr melempar ArgumentError', () {
      // BR-06: TRIAL wajib menyimpan priceAfterTrial.
      final trial = _trial(
        trialEndDate: DateTime.utc(2026, 12, 10),
        priceAfterTrialIdr: null,
      );
      expect(
        () => TrialResolver.convertIfEnded(
          trial,
          today: DateTime.utc(2026, 12, 11),
        ),
        throwsArgumentError,
      );
    });

    test('today yang bukan dateOnly melempar ArgumentError', () {
      final trial = _trial(trialEndDate: DateTime.utc(2026, 12, 10));
      expect(
        () =>
            TrialResolver.convertIfEnded(trial, today: DateTime(2026, 12, 11)),
        throwsArgumentError,
      );
    });
  });

  group('cancel', () {
    test('TRIAL → CANCELLED dengan statusChangedAt hari ini', () {
      // BR-06 (US-12 AC4) + BR-09.
      final trial = _trial(trialEndDate: DateTime.utc(2026, 12, 10));
      final today = DateTime.utc(2026, 12, 5);
      expect(
        TrialResolver.cancel(trial, today: today),
        trial.copyWith(
          status: SubscriptionStatus.cancelled,
          statusChangedAt: today,
        ),
      );
    });

    test('setelah dibatalkan tidak ada pengingat yang direncanakan', () {
      // BR-06: pengingat trial dibatalkan; BR-02: CANCELLED tidak diingatkan.
      final trial = _trial(trialEndDate: DateTime.utc(2026, 12, 10));
      final cancelled = TrialResolver.cancel(
        trial,
        today: DateTime.utc(2026, 12, 5),
      );
      expect(
        ReminderPlanner.planFor(cancelled, now: DateTime(2026, 12, 5, 10)),
        isEmpty,
      );
    });

    test('sudah CANCELLED dikembalikan apa adanya (ketuk dua kali)', () {
      // BR-06: idempoten; statusChangedAt tidak bergeser.
      final trial = _trial(trialEndDate: DateTime.utc(2026, 12, 10));
      final once = TrialResolver.cancel(
        trial,
        today: DateTime.utc(2026, 12, 5),
      );
      final twice = TrialResolver.cancel(
        once,
        today: DateTime.utc(2026, 12, 6),
      );
      expect(twice, same(once));
      expect(twice.statusChangedAt, DateTime.utc(2026, 12, 5));
    });

    test('ACTIVE, PAUSED, EXPIRED melempar ArgumentError', () {
      // BR-06: tombol hanya untuk TRIAL.
      for (final status in [
        SubscriptionStatus.active,
        SubscriptionStatus.paused,
        SubscriptionStatus.expired,
      ]) {
        final sub = _trial(
          trialEndDate: DateTime.utc(2026, 12, 10),
          status: status,
        );
        expect(
          () => TrialResolver.cancel(sub, today: DateTime.utc(2026, 12, 5)),
          throwsArgumentError,
          reason: status.name,
        );
      }
    });

    test('today yang bukan dateOnly melempar ArgumentError', () {
      final trial = _trial(trialEndDate: DateTime.utc(2026, 12, 10));
      expect(
        () => TrialResolver.cancel(trial, today: DateTime(2026, 12, 5)),
        throwsArgumentError,
      );
    });
  });
}
