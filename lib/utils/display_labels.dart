import '../domain/models/billing_period.dart';
import '../domain/models/subscription_status.dart';

// Teks tampilan untuk enum domain. Disimpan di utils (bukan domain) supaya
// domain tidak bergantung pada bahasa tampilan; dipakai UI dan teks
// notifikasi di lapisan data.

extension BillingPeriodLabel on BillingPeriod {
  /// Nama siklus, contoh "Bulanan".
  String get label => switch (this) {
    BillingPeriod.weekly => 'Mingguan',
    BillingPeriod.monthly => 'Bulanan',
    BillingPeriod.quarterly => 'Triwulanan',
    BillingPeriod.yearly => 'Tahunan',
  };

  /// Akhiran harga, contoh "/ bulan" pada "Rp54.990 / bulan".
  String get perLabel => switch (this) {
    BillingPeriod.weekly => '/ minggu',
    BillingPeriod.monthly => '/ bulan',
    BillingPeriod.quarterly => '/ 3 bulan',
    BillingPeriod.yearly => '/ tahun',
  };
}

extension SubscriptionStatusLabel on SubscriptionStatus {
  String get label => switch (this) {
    SubscriptionStatus.trial => 'Trial',
    SubscriptionStatus.active => 'Aktif',
    SubscriptionStatus.paused => 'Dijeda',
    SubscriptionStatus.cancelled => 'Dibatalkan',
    SubscriptionStatus.expired => 'Berakhir',
  };
}

/// Teks pilihan pengingat (BR-04), contoh "3 hari sebelum"; `null` = "Mati".
String reminderLabel(int? daysBefore) =>
    daysBefore == null ? 'Mati' : '$daysBefore hari sebelum';
