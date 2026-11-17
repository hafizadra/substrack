import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../domain/logic/cost_calculator.dart';
import '../../../domain/models/subscription.dart';
import '../../../utils/currency_format.dart';

part 'dashboard_view_model.g.dart';

/// Isi dashboard, dengan teks yang sudah siap ditampilkan (US-07).
class DashboardSummary {
  const DashboardSummary({
    required this.monthlyIdr,
    required this.annualIdr,
    required this.hasSubscriptions,
  });

  /// Menyusun ringkasan dari semua langganan. Total dihitung oleh
  /// [CostCalculator.totals], jadi hanya ACTIVE yang masuk (BR-01, BR-02).
  factory DashboardSummary.from(List<Subscription> subscriptions) {
    final totals = CostCalculator.totals(subscriptions);
    return DashboardSummary(
      monthlyIdr: totals.monthlyIdr,
      annualIdr: totals.annualIdr,
      hasSubscriptions: subscriptions.isNotEmpty,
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
    return ref
        .watch(subscriptionRepositoryProvider)
        .watchAll()
        .map(DashboardSummary.from);
  }

  /// Membangun ulang ringkasan setelah error.
  void retry() => ref.invalidateSelf();
}
