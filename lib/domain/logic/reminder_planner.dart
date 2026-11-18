import '../date_only.dart';
import '../models/billing_period.dart';
import '../models/subscription.dart';
import '../models/subscription_status.dart';

/// Jenis pengingat. `index` dipakai sebagai slot ID notifikasi
/// (0 = tagihan, 1 = trial H-2, 2 = trial H-0).
enum ReminderSlot { billing, trialTwoDaysBefore, trialLastDay }

/// Satu pengingat yang perlu dijadwalkan pada [date] pukul
/// [ReminderPlanner.reminderHour] waktu setempat.
class PlannedReminder {
  PlannedReminder({
    required this.subscriptionId,
    required this.slot,
    required this.date,
    required this.amountIdr,
  }) : assert(isDateOnly(date), 'date harus dateOnly');

  final int subscriptionId;
  final ReminderSlot slot;

  /// Tanggal tanpa jam (lihat [dateOnly]).
  final DateTime date;

  /// Nominal yang akan ditagihkan: `priceIdr`, atau `priceAfterTrialIdr`
  /// untuk pengingat trial.
  final int amountIdr;

  /// ID notifikasi tetap per langganan dan slot (BR-05, BR-10).
  int get notificationId => subscriptionId * 10 + slot.index;

  @override
  bool operator ==(Object other) =>
      other is PlannedReminder &&
      other.subscriptionId == subscriptionId &&
      other.slot == slot &&
      other.date == date &&
      other.amountIdr == amountIdr;

  @override
  int get hashCode => Object.hash(subscriptionId, slot, date, amountIdr);

  @override
  String toString() =>
      'PlannedReminder(subscriptionId: $subscriptionId, slot: ${slot.name}, '
      'date: $date, amountIdr: $amountIdr)';
}

/// Menghitung pengingat yang perlu dijadwalkan (BR-04, BR-05, BR-06, BR-11).
///
/// `now` selalu waktu lokal biasa (`DateTime.now()`), bukan UTC. Yang
/// dibandingkan hanya angka tanggal dan jam yang tertulis, sehingga hasilnya
/// tidak bergantung pada zona waktu. Data yang melanggar invariant melempar
/// [ArgumentError].
abstract final class ReminderPlanner {
  /// Jam pengingat, waktu setempat (BR-04).
  static const reminderHour = 9;

  /// Pilihan hari pengingat sebelum tagihan (BR-04).
  static const allowedDays = [1, 3, 7];

  /// Batas notifikasi terjadwal; batas iOS, dipakai di semua platform (BR-11).
  static const maxScheduled = 64;

  /// `true` bila [days] boleh dipakai untuk [period] (BR-04): `null` (mati),
  /// atau salah satu [allowedDays] yang lebih kecil dari panjang siklus.
  static bool isValidReminderDays(int? days, BillingPeriod period) {
    if (days == null) return true;
    return allowedDays.contains(days) && days < _minCycleDays(period);
  }

  /// [days] yang disesuaikan ke [period] (BR-04): tetap bila sudah valid,
  /// atau diganti ke pilihan valid terbesar yang lebih kecil, atau `null`
  /// (mati) bila tidak ada. Contoh: 7 untuk mingguan menjadi 3.
  ///
  /// Dipakai form saat siklus diganti dan saat mengisi pengingat bawaan
  /// (tugas 6.4b), supaya nilai yang tidak valid tidak pernah tersimpan.
  static int? adjustReminderDays(int? days, BillingPeriod period) {
    // `null` (mati) selalu valid.
    if (days == null || isValidReminderDays(days, period)) return days;
    return allowedDays.reversed
        .where((d) => d < days)
        .where((d) => isValidReminderDays(d, period))
        .firstOrNull;
  }

  /// `true` bila [subscription] mendapat pengingat: TRIAL selalu (H-2 dan
  /// H-0, BR-06), ACTIVE bila pengingat tagihan tidak mati (BR-04), status
  /// lain tidak pernah (US-04 AC3).
  ///
  /// Hanya melihat status dan pengaturan, bukan tanggal, dan tidak butuh
  /// `id`, jadi bisa dipakai untuk langganan yang belum disimpan. Dipakai
  /// form (kapan izin diminta, BR-07) dan banner izin dashboard (US-04 AC5).
  static bool hasReminders(Subscription subscription) =>
      switch (subscription.status) {
        SubscriptionStatus.trial => true,
        SubscriptionStatus.active => subscription.reminderDaysBefore != null,
        SubscriptionStatus.paused ||
        SubscriptionStatus.cancelled ||
        SubscriptionStatus.expired => false,
      };

  /// Pengingat langganan [subscription] yang waktunya masih setelah [now].
  ///
  /// ACTIVE: satu pengingat tagihan untuk siklus terdekat (BR-05).
  /// TRIAL: H-2 dan H-0 dari `trialEndDate`, walaupun `reminderDaysBefore`
  /// null (BR-06). Status lain: kosong (BR-02). Pengingat yang sudah lewat
  /// tidak dipindah ke siklus berikutnya (BR-04).
  static List<PlannedReminder> planFor(
    Subscription subscription, {
    required DateTime now,
  }) {
    _checkLocal(now);
    switch (subscription.status) {
      case SubscriptionStatus.active:
        return _planBilling(subscription, now);
      case SubscriptionStatus.trial:
        return _planTrial(subscription, now);
      case SubscriptionStatus.paused:
      case SubscriptionStatus.cancelled:
      case SubscriptionStatus.expired:
        return const [];
    }
  }

  /// Pengingat semua [subscriptions], terdekat lebih dulu, paling banyak
  /// [limit] (BR-11). Waktu yang sama diurutkan menurut `notificationId`.
  static List<PlannedReminder> planAll(
    Iterable<Subscription> subscriptions, {
    required DateTime now,
    int limit = maxScheduled,
  }) {
    if (limit < 0) {
      throw ArgumentError.value(limit, 'limit', 'tidak boleh negatif');
    }
    final all = [for (final sub in subscriptions) ...planFor(sub, now: now)]
      ..sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        return byDate != 0
            ? byDate
            : a.notificationId.compareTo(b.notificationId);
      });
    return all.take(limit).toList();
  }

  static List<PlannedReminder> _planBilling(Subscription sub, DateTime now) {
    final days = sub.reminderDaysBefore;
    if (!isValidReminderDays(days, sub.billingPeriod)) {
      throw ArgumentError.value(
        days,
        'reminderDaysBefore',
        'tidak valid untuk siklus ${sub.billingPeriod.name}',
      );
    }
    if (days == null) return const [];
    final id = _requireId(sub);
    final date = _daysBefore(sub.nextPaymentDate, days);
    if (!_isAfterNow(date, now)) return const [];
    return [
      PlannedReminder(
        subscriptionId: id,
        slot: ReminderSlot.billing,
        date: date,
        amountIdr: sub.priceIdr,
      ),
    ];
  }

  static List<PlannedReminder> _planTrial(Subscription sub, DateTime now) {
    final id = _requireId(sub);
    final endDate = sub.trialEndDate;
    if (endDate == null) {
      throw ArgumentError.value(
        sub,
        'subscription',
        'TRIAL tanpa trialEndDate',
      );
    }
    final amount = sub.priceAfterTrialIdr;
    if (amount == null) {
      throw ArgumentError.value(
        sub,
        'subscription',
        'TRIAL tanpa priceAfterTrialIdr',
      );
    }
    return [
      for (final (slot, date) in [
        (ReminderSlot.trialTwoDaysBefore, _daysBefore(endDate, 2)),
        (ReminderSlot.trialLastDay, endDate),
      ])
        if (_isAfterNow(date, now))
          PlannedReminder(
            subscriptionId: id,
            slot: slot,
            date: date,
            amountIdr: amount,
          ),
    ];
  }

  /// Panjang siklus terpendek dalam hari (Februari biasa untuk bulanan).
  static int _minCycleDays(BillingPeriod period) => switch (period) {
    BillingPeriod.weekly => 7,
    BillingPeriod.monthly => 28,
    BillingPeriod.quarterly => 89,
    BillingPeriod.yearly => 365,
  };

  /// DateTime.utc menormalkan hari ≤ 0 ke bulan/tahun sebelumnya.
  static DateTime _daysBefore(DateTime date, int days) =>
      DateTime.utc(date.year, date.month, date.day - days);

  /// `true` bila [date] pukul [reminderHour] masih setelah [now]. Keduanya
  /// ditulis ulang sebagai UTC dengan angka yang sama agar perbandingannya
  /// murni angka jam dinding, tanpa efek zona waktu atau DST.
  static bool _isAfterNow(DateTime date, DateTime now) {
    final fireAt = DateTime.utc(date.year, date.month, date.day, reminderHour);
    final wallNow = DateTime.utc(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
      now.second,
      now.millisecond,
      now.microsecond,
    );
    return fireAt.isAfter(wallNow);
  }

  static int _requireId(Subscription sub) {
    final id = sub.id;
    if (id == null) {
      throw ArgumentError.value(sub, 'subscription', 'belum punya id');
    }
    return id;
  }

  static void _checkLocal(DateTime now) {
    if (now.isUtc) {
      throw ArgumentError.value(now, 'now', 'harus waktu lokal, bukan UTC');
    }
  }
}
