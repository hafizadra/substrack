import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/date_only.dart';
import 'package:subscription_tracker/domain/logic/billing_date_calculator.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

/// Menerapkan [BillingDateCalculator.nextCycle] berulang dari [start] dan
/// mengembalikan [start] beserta [count] tanggal berikutnya.
List<DateTime> _cycles(
  DateTime start,
  BillingPeriod period,
  int count, {
  required int billingDay,
  int? billingMonth,
}) {
  final result = [start];
  for (var i = 0; i < count; i++) {
    result.add(
      BillingDateCalculator.nextCycle(
        result.last,
        period,
        billingDay: billingDay,
        billingMonth: billingMonth,
      ),
    );
  }
  return result;
}

Subscription _sub({
  required DateTime nextPaymentDate,
  BillingPeriod period = BillingPeriod.monthly,
  int? billingDay,
  int? billingMonth,
  SubscriptionStatus status = SubscriptionStatus.active,
}) => Subscription(
  name: 'Layanan',
  priceIdr: 54990,
  billingPeriod: period,
  billingDay: billingDay ?? nextPaymentDate.day,
  billingMonth: billingMonth,
  nextPaymentDate: nextPaymentDate,
  status: status,
  statusChangedAt: DateTime.utc(2026, 12, 1),
  createdAt: DateTime(2026, 12, 1, 10),
  updatedAt: DateTime(2026, 12, 1, 10),
);

void main() {
  group('anchorOf', () {
    test('bulanan menyimpan hari saja', () {
      // BR-03: billingDay = tanggal pembayaran.
      expect(
        BillingDateCalculator.anchorOf(
          DateTime.utc(2027, 1, 31),
          BillingPeriod.monthly,
        ),
        (billingDay: 31, billingMonth: null),
      );
    });

    test('mingguan dan kuartalan tidak menyimpan bulan', () {
      // BR-03: billingMonth hanya untuk YEARLY.
      for (final period in [BillingPeriod.weekly, BillingPeriod.quarterly]) {
        expect(
          BillingDateCalculator.anchorOf(DateTime.utc(2027, 5, 12), period),
          (billingDay: 12, billingMonth: null),
        );
      }
    });

    test('tahunan menyimpan hari dan bulan', () {
      // BR-03: YEARLY juga menyimpan billingMonth.
      expect(
        BillingDateCalculator.anchorOf(
          DateTime.utc(2028, 2, 29),
          BillingPeriod.yearly,
        ),
        (billingDay: 29, billingMonth: 2),
      );
    });

    test('menolak tanggal yang punya jam', () {
      expect(
        () => BillingDateCalculator.anchorOf(
          DateTime(2027, 1, 31),
          BillingPeriod.monthly,
        ),
        throwsArgumentError,
      );
    });
  });

  group('nextCycle', () {
    test('bulanan billingDay 31 tidak terkunci di 28 (TC-21)', () {
      // BR-03: 31 Jan → 28 Feb → 31 Mar → 30 Apr → 31 Mei 2027.
      expect(
        _cycles(
          DateTime.utc(2027, 1, 31),
          BillingPeriod.monthly,
          4,
          billingDay: 31,
        ),
        [
          DateTime.utc(2027, 1, 31),
          DateTime.utc(2027, 2, 28),
          DateTime.utc(2027, 3, 31),
          DateTime.utc(2027, 4, 30),
          DateTime.utc(2027, 5, 31),
        ],
      );
    });

    test('bulanan billingDay 30 di tahun kabisat', () {
      // BR-03: 30 Jan 2028 → 29 Feb 2028 → 30 Mar 2028.
      expect(
        _cycles(
          DateTime.utc(2028, 1, 30),
          BillingPeriod.monthly,
          2,
          billingDay: 30,
        ),
        [
          DateTime.utc(2028, 1, 30),
          DateTime.utc(2028, 2, 29),
          DateTime.utc(2028, 3, 30),
        ],
      );
    });

    test('bulanan lintas tahun', () {
      // BR-03: Desember maju ke Januari tahun berikutnya.
      expect(
        BillingDateCalculator.nextCycle(
          DateTime.utc(2027, 12, 15),
          BillingPeriod.monthly,
          billingDay: 15,
        ),
        DateTime.utc(2028, 1, 15),
      );
    });

    test('kuartalan maju 3 bulan dengan pemotongan akhir bulan', () {
      // BR-03: billingDay 31 → 31 Jan → 30 Apr → 31 Jul → 31 Okt → 31 Jan.
      expect(
        _cycles(
          DateTime.utc(2027, 1, 31),
          BillingPeriod.quarterly,
          4,
          billingDay: 31,
        ),
        [
          DateTime.utc(2027, 1, 31),
          DateTime.utc(2027, 4, 30),
          DateTime.utc(2027, 7, 31),
          DateTime.utc(2027, 10, 31),
          DateTime.utc(2028, 1, 31),
        ],
      );
    });

    test('kuartalan dari November ke Februari kabisat', () {
      // BR-03: 30 Nov 2027 → 29 Feb 2028 → 30 Mei 2028.
      expect(
        _cycles(
          DateTime.utc(2027, 11, 30),
          BillingPeriod.quarterly,
          2,
          billingDay: 30,
        ),
        [
          DateTime.utc(2027, 11, 30),
          DateTime.utc(2028, 2, 29),
          DateTime.utc(2028, 5, 30),
        ],
      );
    });

    test('mingguan maju 7 hari lintas bulan dan tahun', () {
      // BR-03: WEEKLY maju 7 hari.
      expect(
        _cycles(
          DateTime.utc(2027, 12, 21),
          BillingPeriod.weekly,
          2,
          billingDay: 21,
        ),
        [
          DateTime.utc(2027, 12, 21),
          DateTime.utc(2027, 12, 28),
          DateTime.utc(2028, 1, 4),
        ],
      );
    });

    test('mingguan melewati 29 Februari kabisat', () {
      // BR-03: 25 Feb 2028 + 7 hari = 3 Mar 2028.
      expect(
        BillingDateCalculator.nextCycle(
          DateTime.utc(2028, 2, 25),
          BillingPeriod.weekly,
          billingDay: 25,
        ),
        DateTime.utc(2028, 3, 3),
      );
    });

    test('tahunan 29 Feb → 28 Feb tahun biasa → 29 Feb kabisat', () {
      // BR-03: 29 Feb 2028 → 28 Feb 2029, 2030, 2031 → 29 Feb 2032.
      expect(
        _cycles(
          DateTime.utc(2028, 2, 29),
          BillingPeriod.yearly,
          4,
          billingDay: 29,
          billingMonth: 2,
        ),
        [
          DateTime.utc(2028, 2, 29),
          DateTime.utc(2029, 2, 28),
          DateTime.utc(2030, 2, 28),
          DateTime.utc(2031, 2, 28),
          DateTime.utc(2032, 2, 29),
        ],
      );
    });

    test('tahunan tanggal biasa', () {
      // BR-03: YEARLY maju 1 tahun.
      expect(
        BillingDateCalculator.nextCycle(
          DateTime.utc(2027, 8, 17),
          BillingPeriod.yearly,
          billingDay: 17,
          billingMonth: 8,
        ),
        DateTime.utc(2028, 8, 17),
      );
    });

    test('hasil selalu tanggal tanpa jam', () {
      for (final period in BillingPeriod.values) {
        final next = BillingDateCalculator.nextCycle(
          DateTime.utc(2027, 1, 31),
          period,
          billingDay: 31,
          billingMonth: 1,
        );
        expect(isDateOnly(next), isTrue, reason: period.name);
      }
    });

    test('menolak billingDay di luar 1–31', () {
      for (final day in [0, 32]) {
        expect(
          () => BillingDateCalculator.nextCycle(
            DateTime.utc(2027, 1, 1),
            BillingPeriod.monthly,
            billingDay: day,
          ),
          throwsArgumentError,
          reason: 'billingDay $day',
        );
      }
    });

    test('menolak tahunan tanpa billingMonth atau di luar 1–12', () {
      for (final month in [null, 0, 13]) {
        expect(
          () => BillingDateCalculator.nextCycle(
            DateTime.utc(2027, 1, 1),
            BillingPeriod.yearly,
            billingDay: 1,
            billingMonth: month,
          ),
          throwsArgumentError,
          reason: 'billingMonth $month',
        );
      }
    });

    test('menolak tanggal yang punya jam', () {
      expect(
        () => BillingDateCalculator.nextCycle(
          DateTime(2027, 1, 1),
          BillingPeriod.monthly,
          billingDay: 1,
        ),
        throwsArgumentError,
      );
    });
  });

  group('nextPaymentDateRange', () {
    ({DateTime first, DateTime last}) range(
      DateTime from,
      BillingPeriod period,
    ) => BillingDateCalculator.nextPaymentDateRange(from, period);

    // BR-13: hari ini sampai hari ini + 1 siklus.
    test('batas akhir = dari + 1 siklus untuk tiap siklus', () {
      final from = DateTime.utc(2026, 11, 17);

      expect(range(from, BillingPeriod.weekly), (
        first: from,
        last: DateTime.utc(2026, 11, 24),
      ));
      expect(range(from, BillingPeriod.monthly), (
        first: from,
        last: DateTime.utc(2026, 12, 17),
      ));
      expect(range(from, BillingPeriod.quarterly), (
        first: from,
        last: DateTime.utc(2027, 2, 17),
      ));
      expect(range(from, BillingPeriod.yearly), (
        first: from,
        last: DateTime.utc(2027, 11, 17),
      ));
    });

    // BR-13 + BR-03: bulan yang lebih pendek dipotong ke hari terakhirnya.
    test('akhir bulan dipotong seperti BR-03', () {
      expect(
        range(DateTime.utc(2027, 1, 31), BillingPeriod.monthly).last,
        DateTime.utc(2027, 2, 28),
      );
      expect(
        range(DateTime.utc(2028, 1, 31), BillingPeriod.monthly).last,
        DateTime.utc(2028, 2, 29),
      );
      expect(
        range(DateTime.utc(2026, 11, 30), BillingPeriod.quarterly).last,
        DateTime.utc(2027, 2, 28),
      );
      expect(
        range(DateTime.utc(2028, 2, 29), BillingPeriod.yearly).last,
        DateTime.utc(2029, 2, 28),
      );
    });

    // BR-13: mingguan melewati akhir tahun.
    test('mingguan melewati akhir tahun', () {
      expect(
        range(DateTime.utc(2026, 12, 28), BillingPeriod.weekly).last,
        DateTime.utc(2027, 1, 4),
      );
    });

    test('dari yang bukan tanggal tanpa jam ditolak', () {
      expect(
        () => range(DateTime(2026, 11, 17), BillingPeriod.monthly),
        throwsArgumentError,
      );
      expect(
        () => range(DateTime.utc(2026, 11, 17, 9), BillingPeriod.weekly),
        throwsArgumentError,
      );
    });
  });

  group('rollForward', () {
    test('tertinggal beberapa siklus dimajukan sampai ≥ hari ini', () {
      // BR-03 (TC-21): dari 31 Jan 2027, dibuka 15 Apr 2027 → 30 Apr 2027.
      final sub = _sub(nextPaymentDate: DateTime.utc(2027, 1, 31));
      final result = BillingDateCalculator.rollForward(
        sub,
        today: DateTime.utc(2027, 4, 15),
      );
      expect(result.nextPaymentDate, DateTime.utc(2027, 4, 30));
    });

    test('billingDay dipakai walau nextPaymentDate sudah terpotong', () {
      // BR-03: tersimpan 28 Feb dengan billingDay 31 → 31 Mar, bukan 28 Mar.
      final sub = _sub(
        nextPaymentDate: DateTime.utc(2027, 2, 28),
        billingDay: 31,
      );
      final result = BillingDateCalculator.rollForward(
        sub,
        today: DateTime.utc(2027, 3, 1),
      );
      expect(result.nextPaymentDate, DateTime.utc(2027, 3, 31));
    });

    test('mingguan tertinggal lama', () {
      // BR-03: 4 Jan 2027 + 7 hari berulang, dibuka 1 Mar 2027 → 1 Mar 2027.
      final sub = _sub(
        nextPaymentDate: DateTime.utc(2027, 1, 4),
        period: BillingPeriod.weekly,
      );
      final result = BillingDateCalculator.rollForward(
        sub,
        today: DateTime.utc(2027, 3, 1),
      );
      expect(result.nextPaymentDate, DateTime.utc(2027, 3, 1));
    });

    test('tahunan 29 Feb dibuka setelah beberapa tahun', () {
      // BR-03: 29 Feb 2028, dibuka 1 Mar 2031 → 29 Feb 2032.
      final sub = _sub(
        nextPaymentDate: DateTime.utc(2028, 2, 29),
        period: BillingPeriod.yearly,
        billingMonth: 2,
      );
      final result = BillingDateCalculator.rollForward(
        sub,
        today: DateTime.utc(2031, 3, 1),
      );
      expect(result.nextPaymentDate, DateTime.utc(2032, 2, 29));
    });

    test('tagihan tepat hari ini tidak dimajukan', () {
      // BR-03: dimajukan hanya bila nextPaymentDate < hari ini.
      final sub = _sub(nextPaymentDate: DateTime.utc(2027, 3, 10));
      final result = BillingDateCalculator.rollForward(
        sub,
        today: DateTime.utc(2027, 3, 10),
      );
      expect(result, sub);
    });

    test('tagihan di masa depan tidak berubah', () {
      // BR-03.
      final sub = _sub(nextPaymentDate: DateTime.utc(2027, 3, 10));
      final result = BillingDateCalculator.rollForward(
        sub,
        today: DateTime.utc(2027, 3, 1),
      );
      expect(result, sub);
    });

    test('hanya ACTIVE yang dimajukan', () {
      // BR-03: status lain tidak di-roll-forward.
      for (final status in SubscriptionStatus.values.where(
        (s) => s != SubscriptionStatus.active,
      )) {
        final sub = _sub(
          nextPaymentDate: DateTime.utc(2027, 1, 31),
          status: status,
        );
        final result = BillingDateCalculator.rollForward(
          sub,
          today: DateTime.utc(2027, 4, 15),
        );
        expect(result, sub, reason: status.name);
      }
    });

    test('hanya nextPaymentDate yang berubah, updatedAt tetap', () {
      // BR-03: updatedAt diisi repository saat menyimpan.
      final sub = _sub(nextPaymentDate: DateTime.utc(2027, 1, 31));
      final result = BillingDateCalculator.rollForward(
        sub,
        today: DateTime.utc(2027, 2, 1),
      );
      expect(result, sub.copyWith(nextPaymentDate: DateTime.utc(2027, 2, 28)));
      expect(result.updatedAt, sub.updatedAt);
      expect(isDateOnly(result.nextPaymentDate), isTrue);
    });

    test('menolak hari ini yang punya jam', () {
      final sub = _sub(nextPaymentDate: DateTime.utc(2027, 1, 31));
      expect(
        () => BillingDateCalculator.rollForward(
          sub,
          today: DateTime(2027, 2, 1, 8),
        ),
        throwsArgumentError,
      );
    });

    test('data rusak melempar ArgumentError', () {
      // YEARLY tanpa billingMonth melanggar BR-03; pemanggil (6.3) yang
      // menangkap per langganan.
      final sub = _sub(
        nextPaymentDate: DateTime.utc(2027, 1, 31),
        period: BillingPeriod.yearly,
      );
      expect(
        () => BillingDateCalculator.rollForward(
          sub,
          today: DateTime.utc(2028, 2, 1),
        ),
        throwsArgumentError,
      );
    });
  });
}
