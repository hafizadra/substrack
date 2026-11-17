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
    this.statusChangedLabel,
  });

  /// Menyusun teks kartu untuk [subscription] relatif terhadap [today].
  ///
  /// - ACTIVE: sisa hari ke `nextPaymentDate`, tanpa label status.
  /// - TRIAL: label "Trial" dan sisa hari ke `trialEndDate`. Trial dikenali
  ///   dari status, bukan dari field trial, karena field itu tetap tersimpan
  ///   setelah konversi (BR-06).
  /// - PAUSED, CANCELLED, EXPIRED: label status dan tanggal perubahan
  ///   status (BR-09, US-06 AC2); tidak ada tagihan yang ditunggu (BR-02).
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
          statusChangedLabel:
              'Sejak ${formatDate(subscription.statusChangedAt)}',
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

  /// Contoh "Sejak 17 Nov 2026"; hanya untuk PAUSED, CANCELLED, EXPIRED.
  final String? statusChangedLabel;

  /// `true` untuk langganan yang tidak berjalan; kartunya diredupkan.
  bool get isInactive => switch (subscription.status) {
    SubscriptionStatus.paused ||
    SubscriptionStatus.cancelled ||
    SubscriptionStatus.expired => true,
    SubscriptionStatus.active || SubscriptionStatus.trial => false,
  };
}

/// Pilihan "Aktif | Tidak aktif" di tab Langganan.
enum SubscriptionListFilter {
  /// ACTIVE dan TRIAL (bawaan).
  active,

  /// PAUSED, CANCELLED, EXPIRED (US-06 AC2).
  inactive;

  bool includes(SubscriptionStatus status) => switch (status) {
    SubscriptionStatus.active || SubscriptionStatus.trial => this == active,
    SubscriptionStatus.paused ||
    SubscriptionStatus.cancelled ||
    SubscriptionStatus.expired => this == inactive,
  };
}

/// Isi tab Langganan: pilihan yang aktif dan kartu yang lolos saringannya.
class SubscriptionListState {
  const SubscriptionListState({required this.filter, required this.items});

  /// Menyaring [all] menurut [filter].
  ///
  /// "Aktif" memakai urutan repository (tagihan terdekat). "Tidak aktif"
  /// diurutkan dari perubahan status terbaru, lalu `id`.
  factory SubscriptionListState.from(
    List<SubscriptionListItem> all, {
    required SubscriptionListFilter filter,
  }) {
    final items = [
      for (final item in all)
        if (filter.includes(item.subscription.status)) item,
    ];
    if (filter == SubscriptionListFilter.inactive) {
      items.sort((a, b) {
        final byDate = b.subscription.statusChangedAt.compareTo(
          a.subscription.statusChangedAt,
        );
        if (byDate != 0) return byDate;
        return (a.subscription.id ?? 0).compareTo(b.subscription.id ?? 0);
      });
    }
    return SubscriptionListState(filter: filter, items: items);
  }

  final SubscriptionListFilter filter;
  final List<SubscriptionListItem> items;
}

/// ViewModel tab Langganan (US-02, US-05, US-06 AC2).
///
/// `build` mengembalikan Stream, jadi setiap perubahan data di repository
/// langsung menjadi state baru dan daftar digambar ulang. Penyaringan
/// "Aktif | Tidak aktif" dilakukan di sini, bukan di View.
@riverpod
class SubscriptionListViewModel extends _$SubscriptionListViewModel {
  var _filter = SubscriptionListFilter.active;

  /// Semua kartu dari kiriman `watchAll` terakhir, sebelum disaring.
  var _all = const <SubscriptionListItem>[];

  @override
  Stream<SubscriptionListState> build() {
    final today = ref.watch(todayProvider);
    return ref.watch(subscriptionRepositoryProvider).watchAll().map((
      subscriptions,
    ) {
      _all = [
        for (final s in subscriptions)
          SubscriptionListItem.from(s, today: today),
      ];
      return SubscriptionListState.from(_all, filter: _filter);
    });
  }

  /// Mengganti pilihan "Aktif | Tidak aktif". Daftar terakhir disaring
  /// ulang tanpa mendengarkan `watchAll` lagi.
  void setFilter(SubscriptionListFilter filter) {
    _filter = filter;
    if (state case AsyncData()) {
      state = AsyncData(SubscriptionListState.from(_all, filter: filter));
    }
  }

  /// Membangun ulang daftar setelah error.
  void retry() => ref.invalidateSelf();
}
