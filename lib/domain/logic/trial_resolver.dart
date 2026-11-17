import '../date_only.dart';
import '../models/subscription.dart';
import '../models/subscription_status.dart';
import 'billing_date_calculator.dart';

/// Validasi, konversi, dan pembatalan free trial (BR-06, US-12).
///
/// Semua tanggal berbentuk tanggal tanpa jam (lihat [dateOnly]). Data yang
/// melanggar invariant melempar [ArgumentError].
abstract final class TrialResolver {
  /// `true` bila [end] tidak lebih awal dari [start] (US-12 AC5). Trial yang
  /// mulai dan berakhir di hari yang sama (trial 1 hari) diterima.
  static bool isValidTrialPeriod(DateTime start, DateTime end) {
    _checkDateOnly(start, 'start');
    _checkDateOnly(end, 'end');
    return !end.isBefore(start);
  }

  /// Mengonversi TRIAL yang `trialEndDate`-nya sudah lewat ([today] >
  /// `trialEndDate`) menjadi ACTIVE (BR-06). Status lain, atau trial yang
  /// belum lewat, dikembalikan apa adanya.
  ///
  /// Field trial tetap disimpan sebagai riwayat; `isConverted` menandai
  /// bahwa langganan ini hasil konversi. `updatedAt` tidak diubah;
  /// repository yang mengisinya saat menyimpan.
  static Subscription convertIfEnded(
    Subscription subscription, {
    required DateTime today,
  }) {
    _checkDateOnly(today, 'today');
    if (subscription.status != SubscriptionStatus.trial) return subscription;
    final endDate = subscription.trialEndDate;
    if (endDate == null) {
      throw ArgumentError.value(
        subscription,
        'subscription',
        'TRIAL tanpa trialEndDate',
      );
    }
    final priceAfterTrial = subscription.priceAfterTrialIdr;
    if (priceAfterTrial == null) {
      throw ArgumentError.value(
        subscription,
        'subscription',
        'TRIAL tanpa priceAfterTrialIdr',
      );
    }
    if (!today.isAfter(endDate)) return subscription;

    final anchor = BillingDateCalculator.anchorOf(
      endDate,
      subscription.billingPeriod,
    );
    final converted = subscription.copyWith(
      status: SubscriptionStatus.active,
      priceIdr: priceAfterTrial,
      nextPaymentDate: endDate,
      billingDay: anchor.billingDay,
      billingMonth: () => anchor.billingMonth,
      isConverted: true,
      statusChangedAt: today,
    );
    return BillingDateCalculator.rollForward(converted, today: today);
  }

  /// Tombol "Saya sudah membatalkan trial ini" (BR-06, US-12 AC4): TRIAL →
  /// CANCELLED dengan `statusChangedAt` = [today] (BR-09).
  ///
  /// Langganan yang sudah CANCELLED dikembalikan apa adanya, supaya aman bila
  /// tombol diketuk dua kali. Status lain melempar [ArgumentError].
  /// Pembatalan notifikasinya dilakukan `NotificationService` (BR-10).
  static Subscription cancel(
    Subscription subscription, {
    required DateTime today,
  }) {
    _checkDateOnly(today, 'today');
    switch (subscription.status) {
      case SubscriptionStatus.trial:
        return subscription.copyWith(
          status: SubscriptionStatus.cancelled,
          statusChangedAt: today,
        );
      case SubscriptionStatus.cancelled:
        return subscription;
      case SubscriptionStatus.active:
      case SubscriptionStatus.paused:
      case SubscriptionStatus.expired:
        throw ArgumentError.value(
          subscription.status,
          'subscription.status',
          'hanya TRIAL yang bisa dibatalkan lewat tombol trial',
        );
    }
  }

  static void _checkDateOnly(DateTime value, String name) {
    if (!isDateOnly(value)) {
      throw ArgumentError.value(value, name, 'harus tanggal tanpa jam (UTC)');
    }
  }
}
