import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../domain/logic/cost_calculator.dart';
import '../../../domain/models/subscription.dart';
import '../../../domain/models/subscription_status.dart';
import '../../../utils/currency_format.dart';
import '../../../utils/date_format.dart';
import '../../../utils/display_labels.dart';
import '../../core/today_provider.dart';

part 'dashboard_view_model.g.dart';

/// Trial yang paling dekat berakhir, dengan teks siap tampil.
class NearestTrial {
  const NearestTrial({
    required this.subscription,
    required this.dueLabel,
    this.priceAfterTrialLabel,
  });

  final Subscription subscription;

  /// Contoh "3 hari lagi · berakhir 20 Nov 2026"; trial yang sudah lewat
  /// tetapi belum dikonversi (BR-06) menjadi "Lewat 2 hari · …".
  final String dueLabel;

  /// Contoh "Lalu Rp54.990 / bulan"; `null` bila harga setelah trial kosong.
  final String? priceAfterTrialLabel;
}

/// Isi dashboard, dengan teks yang sudah siap ditampilkan (US-07).
class DashboardSummary {
  const DashboardSummary({
    required this.monthlyIdr,
    required this.annualIdr,
    required this.hasSubscriptions,
    required this.activeCount,
    this.nearestTrial,
  });

  /// Menyusun ringkasan dari semua langganan relatif terhadap [today].
  ///
  /// - Total dihitung oleh [CostCalculator.totals], jadi hanya ACTIVE yang
  ///   masuk (BR-01, BR-02).
  /// - Trial terdekat = status TRIAL dengan `trialEndDate` paling awal; bila
  ///   tanggalnya sama, id terkecil. Trial dikenali dari status, bukan dari
  ///   field trial, karena field itu tetap tersimpan setelah konversi
  ///   (BR-06). TRIAL tanpa `trialEndDate` (data rusak) dilewati, supaya
  ///   total dan ringkasan lain tetap tampil.
  factory DashboardSummary.from(
    List<Subscription> subscriptions, {
    required DateTime today,
  }) {
    final totals = CostCalculator.totals(subscriptions);
    return DashboardSummary(
      monthlyIdr: totals.monthlyIdr,
      annualIdr: totals.annualIdr,
      hasSubscriptions: subscriptions.isNotEmpty,
      activeCount: subscriptions
          .where((s) => s.status == SubscriptionStatus.active)
          .length,
      nearestTrial: _nearestTrial(subscriptions, today: today),
    );
  }

  static NearestTrial? _nearestTrial(
    List<Subscription> subscriptions, {
    required DateTime today,
  }) {
    // Tanggal disimpan bersama langganannya supaya tidak perlu dibaca ulang
    // dari field nullable.
    (Subscription, DateTime)? nearest;
    for (final s in subscriptions) {
      final endDate = s.trialEndDate;
      if (s.status != SubscriptionStatus.trial || endDate == null) continue;
      if (nearest case (final best, final bestEnd)) {
        final isNearer =
            endDate.isBefore(bestEnd) ||
            (endDate == bestEnd && (s.id ?? 0) < (best.id ?? 0));
        if (!isNearer) continue;
      }
      nearest = (s, endDate);
    }
    if (nearest == null) return null;

    final (subscription, endDate) = nearest;
    final price = subscription.priceAfterTrialIdr;
    return NearestTrial(
      subscription: subscription,
      dueLabel:
          '${formatRemainingDays(endDate, today: today)}'
          ' · berakhir ${formatDate(endDate)}',
      priceAfterTrialLabel: price == null
          ? null
          : 'Lalu ${formatIdr(price)} ${subscription.billingPeriod.perLabel}',
    );
  }

  final int monthlyIdr;
  final int annualIdr;

  /// `false` bila belum ada langganan sama sekali (status apa pun); layar
  /// lalu menampilkan ajakan menambah langganan.
  final bool hasSubscriptions;

  /// Contoh "Rp200.000"; "Rp0" bila tidak ada ACTIVE (US-07 AC4).
  String get monthlyLabel => formatIdr(monthlyIdr);

  /// Contoh "Rp2.400.000".
  String get annualLabel => formatIdr(annualIdr);

  /// Jumlah langganan ACTIVE (BR-02).
  final int activeCount;

  /// `null` bila tidak ada TRIAL yang punya tanggal berakhir.
  final NearestTrial? nearestTrial;
}

/// ViewModel tab Dashboard (US-07).
///
/// Sama seperti daftar langganan, `build` mengembalikan Stream dari
/// `watchAll()`, jadi total ikut berubah setiap kali langganan ditambah,
/// diubah, atau dihapus (US-07 AC3).
@riverpod
class DashboardViewModel extends _$DashboardViewModel {
  @override
  Stream<DashboardSummary> build() {
    final today = ref.watch(todayProvider);
    return ref
        .watch(subscriptionRepositoryProvider)
        .watchAll()
        .map(
          (subscriptions) => DashboardSummary.from(subscriptions, today: today),
        );
  }

  /// Membangun ulang ringkasan setelah error.
  void retry() => ref.invalidateSelf();
}
