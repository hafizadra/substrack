import '../date_only.dart';
import '../models/billing_period.dart';
import '../models/subscription.dart';
import '../models/subscription_status.dart';

/// Perhitungan tanggal tagihan berikutnya dan roll-forward (BR-03).
///
/// Semua tanggal masuk dan keluar berbentuk tanggal tanpa jam (lihat
/// [dateOnly]). Data yang melanggar invariant melempar [ArgumentError].
abstract final class BillingDateCalculator {
  /// `billingDay` dan `billingMonth` yang disimpan untuk tanggal pembayaran
  /// [date] (BR-03). `billingMonth` hanya diisi untuk [BillingPeriod.yearly].
  static ({int billingDay, int? billingMonth}) anchorOf(
    DateTime date,
    BillingPeriod period,
  ) {
    _checkDateOnly(date, 'date');
    return (
      billingDay: date.day,
      billingMonth: period == BillingPeriod.yearly ? date.month : null,
    );
  }

  /// Tanggal tagihan satu siklus sesudah [current] (BR-03).
  ///
  /// Bulanan/kuartalan/tahunan memakai [billingDay], dipotong ke hari
  /// terakhir bulan bila bulan itu lebih pendek, sehingga 31 Jan → 28 Feb →
  /// 31 Mar. Tahunan juga memakai [billingMonth]. [billingMonth] diabaikan
  /// untuk siklus selain tahunan.
  static DateTime nextCycle(
    DateTime current,
    BillingPeriod period, {
    required int billingDay,
    int? billingMonth,
  }) {
    _checkDateOnly(current, 'current');
    if (billingDay < 1 || billingDay > 31) {
      throw ArgumentError.value(billingDay, 'billingDay', 'harus 1–31');
    }
    switch (period) {
      case BillingPeriod.weekly:
        // DateTime.utc menormalkan hari yang melewati akhir bulan.
        return DateTime.utc(current.year, current.month, current.day + 7);
      case BillingPeriod.monthly:
        return _addMonths(current, 1, billingDay);
      case BillingPeriod.quarterly:
        return _addMonths(current, 3, billingDay);
      case BillingPeriod.yearly:
        if (billingMonth == null || billingMonth < 1 || billingMonth > 12) {
          throw ArgumentError.value(
            billingMonth,
            'billingMonth',
            'harus 1–12 untuk siklus tahunan',
          );
        }
        return _clamped(current.year + 1, billingMonth, billingDay);
    }
  }

  /// Rentang tanggal tagihan berikutnya yang konsisten dengan siklus bila
  /// dihitung dari [from] (BR-13): [from] sampai [from] + 1 siklus, kedua
  /// ujungnya termasuk.
  ///
  /// Tanggal akhir memakai [nextCycle] dengan anchor dari [from], jadi bulan
  /// yang lebih pendek dipotong seperti BR-03: 31 Jan + 1 bulan = 28 Feb,
  /// 29 Feb 2028 + 1 tahun = 28 Feb 2029.
  static ({DateTime first, DateTime last}) nextPaymentDateRange(
    DateTime from,
    BillingPeriod period,
  ) {
    _checkDateOnly(from, 'from');
    return (
      first: from,
      last: nextCycle(
        from,
        period,
        billingDay: from.day,
        billingMonth: from.month,
      ),
    );
  }

  /// Memajukan `nextPaymentDate` langganan ACTIVE satu siklus berulang kali
  /// sampai ≥ [today] (BR-03). Status lain, atau tanggal yang sudah ≥ [today],
  /// dikembalikan apa adanya. `updatedAt` tidak diubah; repository yang
  /// mengisinya saat menyimpan.
  static Subscription rollForward(
    Subscription subscription, {
    required DateTime today,
  }) {
    _checkDateOnly(today, 'today');
    if (subscription.status != SubscriptionStatus.active ||
        !subscription.nextPaymentDate.isBefore(today)) {
      return subscription;
    }
    var date = subscription.nextPaymentDate;
    while (date.isBefore(today)) {
      date = nextCycle(
        date,
        subscription.billingPeriod,
        billingDay: subscription.billingDay,
        billingMonth: subscription.billingMonth,
      );
    }
    return subscription.copyWith(nextPaymentDate: date);
  }

  static DateTime _addMonths(DateTime current, int months, int billingDay) {
    // Bulan ke-13 dinormalkan DateTime.utc menjadi Januari tahun berikutnya;
    // di sini dihitung manual agar _clamped menerima bulan 1–12.
    final index = current.month - 1 + months;
    return _clamped(current.year + index ~/ 12, index % 12 + 1, billingDay);
  }

  static DateTime _clamped(int year, int month, int billingDay) {
    final last = _daysInMonth(year, month);
    return DateTime.utc(year, month, billingDay > last ? last : billingDay);
  }

  /// Hari ke-0 bulan berikutnya = hari terakhir bulan [month].
  static int _daysInMonth(int year, int month) =>
      DateTime.utc(year, month + 1, 0).day;

  static void _checkDateOnly(DateTime value, String name) {
    if (!isDateOnly(value)) {
      throw ArgumentError.value(value, name, 'harus tanggal tanpa jam (UTC)');
    }
  }
}
