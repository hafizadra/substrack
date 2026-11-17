import '../models/billing_period.dart';
import '../models/subscription.dart';
import '../models/subscription_status.dart';

/// Perhitungan biaya langganan dalam rupiah bulat (BR-01, BR-02).
abstract final class CostCalculator {
  /// Biaya tahunan satu langganan dengan harga [priceIdr] per siklus (BR-01).
  static int annualCost(BillingPeriod period, int priceIdr) => switch (period) {
    BillingPeriod.weekly => priceIdr * 52,
    BillingPeriod.monthly => priceIdr * 12,
    BillingPeriod.quarterly => priceIdr * 4,
    BillingPeriod.yearly => priceIdr,
  };

  /// `true` bila langganan dengan [status] ini masuk total (BR-02).
  /// TRIAL baru dihitung setelah dikonversi menjadi ACTIVE (BR-06).
  static bool isCounted(SubscriptionStatus status) =>
      status == SubscriptionStatus.active;

  /// Total tahunan = jumlah biaya tahunan langganan yang dihitung.
  /// Total bulanan = total tahunan ÷ 12, dibulatkan ke rupiah terdekat
  /// (0,5 ke atas), tanpa pembulatan antara (BR-01).
  static ({int annualIdr, int monthlyIdr}) totals(
    Iterable<Subscription> subscriptions,
  ) {
    var annual = 0;
    for (final s in subscriptions) {
      if (isCounted(s.status)) {
        annual += annualCost(s.billingPeriod, s.priceIdr);
      }
    }
    // Menambah 6 (setengah dari 12) sebelum pembagian bulat = pembulatan
    // 0,5 ke atas tanpa double.
    return (annualIdr: annual, monthlyIdr: (annual + 6) ~/ 12);
  }
}
