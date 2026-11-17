import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../domain/models/subscription.dart';
import '../../../domain/models/subscription_status.dart';
import '../../../utils/currency_format.dart';
import '../../../utils/date_format.dart';
import '../../core/display_labels.dart';
import '../../core/today_provider.dart';

part 'subscription_list_view_model.g.dart';

/// Satu baris daftar langganan, dengan teks yang sudah siap ditampilkan.
class SubscriptionListItem {
  const SubscriptionListItem({
    required this.subscription,
    required this.priceLabel,
    this.statusLabel,
    this.dueLabel,
  });

  /// Menyusun teks kartu untuk [subscription] relatif terhadap [today].
  ///
  /// - ACTIVE: sisa hari ke `nextPaymentDate`, tanpa label status.
  /// - TRIAL: label "Trial" dan sisa hari ke `trialEndDate`. Trial dikenali
  ///   dari status, bukan dari field trial, karena field itu tetap tersimpan
  ///   setelah konversi (BR-06).
  /// - PAUSED, CANCELLED, EXPIRED: hanya label status; tidak ada tagihan
  ///   yang ditunggu (BR-02).
  ///
  /// Melempar [ArgumentError] bila TRIAL tidak punya `trialEndDate` atau
  /// `priceAfterTrialIdr` (data rusak).
  factory SubscriptionListItem.from(
    Subscription subscription, {
    required DateTime today,
  }) {
    final per = subscription.billingPeriod.perLabel;

    switch (subscription.status) {
      case SubscriptionStatus.active:
        final date = subscription.nextPaymentDate;
        return SubscriptionListItem(
          subscription: subscription,
          priceLabel: '${formatIdr(subscription.priceIdr)} $per',
          dueLabel:
              '${formatRemainingDays(date, today: today)} · ${formatDate(date)}',
        );
      case SubscriptionStatus.trial:
        final endDate = subscription.trialEndDate;
        final priceAfterTrial = subscription.priceAfterTrialIdr;
        if (endDate == null || priceAfterTrial == null) {
          throw ArgumentError.value(
            subscription,
            'subscription',
            'TRIAL wajib punya trialEndDate dan priceAfterTrialIdr',
          );
        }
        return SubscriptionListItem(
          subscription: subscription,
          priceLabel: '${formatIdr(priceAfterTrial)} $per setelah trial',
          statusLabel: subscription.status.label,
          dueLabel:
              '${formatRemainingDays(endDate, today: today)}'
              ' · trial berakhir ${formatDate(endDate)}',
        );
      case SubscriptionStatus.paused ||
          SubscriptionStatus.cancelled ||
          SubscriptionStatus.expired:
        return SubscriptionListItem(
          subscription: subscription,
          priceLabel: '${formatIdr(subscription.priceIdr)} $per',
          statusLabel: subscription.status.label,
        );
    }
  }

  final Subscription subscription;

  /// Contoh "Rp54.990 / bulan".
  final String priceLabel;

  /// Label status, contoh "Trial" atau "Dijeda"; `null` untuk ACTIVE.
  final String? statusLabel;

  /// Contoh "3 hari lagi · 20 Nov 2026"; `null` bila tidak ada tanggal
  /// yang ditunggu (PAUSED, CANCELLED, EXPIRED).
  final String? dueLabel;

  /// `true` untuk langganan yang tidak berjalan; kartunya diredupkan.
  bool get isInactive => switch (subscription.status) {
    SubscriptionStatus.paused ||
    SubscriptionStatus.cancelled ||
    SubscriptionStatus.expired => true,
    SubscriptionStatus.active || SubscriptionStatus.trial => false,
  };
}

/// ViewModel tab Langganan (US-02, US-05).
///
/// `build` mengembalikan Stream, jadi setiap perubahan data di repository
/// langsung menjadi state baru dan daftar digambar ulang.
@riverpod
class SubscriptionListViewModel extends _$SubscriptionListViewModel {
  @override
  Stream<List<SubscriptionListItem>> build() {
    final today = ref.watch(todayProvider);
    return ref
        .watch(subscriptionRepositoryProvider)
        .watchAll()
        .map(
          (subscriptions) => [
            for (final s in subscriptions)
              SubscriptionListItem.from(s, today: today),
          ],
        );
  }

  /// Membangun ulang daftar setelah error.
  void retry() => ref.invalidateSelf();
}
