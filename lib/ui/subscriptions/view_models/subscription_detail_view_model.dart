import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../domain/logic/trial_resolver.dart';
import '../../../domain/models/category.dart';
import '../../../domain/models/subscription.dart';
import '../../../domain/models/subscription_status.dart';
import '../../../utils/date_format.dart';
import '../../../utils/display_labels.dart';
import '../../core/today_provider.dart';
import 'subscription_list_view_model.dart';

part 'subscription_detail_view_model.g.dart';

/// Isi layar detail satu langganan, dengan teks yang sudah siap ditampilkan.
class SubscriptionDetail {
  const SubscriptionDetail({
    required this.subscription,
    required this.rows,
    this.isDeleting = false,
    this.isCancellingTrial = false,
  });

  /// Menyusun baris detail [subscription] relatif terhadap [today].
  ///
  /// Biaya memakai label yang sama dengan kartu daftar (TRIAL: harga setelah
  /// trial). Tanggal yang ditunggu hanya ada untuk ACTIVE (tagihan) dan
  /// TRIAL (akhir trial); status lain tidak ditagih dan tidak diingatkan
  /// (BR-02), jadi baris tanggal dan pengingatnya tidak ditampilkan.
  ///
  /// Melempar [ArgumentError] bila TRIAL tidak punya `trialEndDate` atau
  /// `priceAfterTrialIdr` (lihat [SubscriptionListItem.from]).
  factory SubscriptionDetail.from(
    Subscription subscription, {
    required DateTime today,
    required List<Category> categories,
  }) {
    final item = SubscriptionListItem.from(subscription, today: today);
    final categoryName = categories
        .where((c) => c.id == subscription.categoryId)
        .firstOrNull
        ?.name;
    final trialEndDate = subscription.trialEndDate;

    String dueOf(DateTime date) =>
        '${formatRemainingDays(date, today: today)} · ${formatDate(date)}';

    return SubscriptionDetail(
      subscription: subscription,
      rows: [
        (label: 'Biaya', value: item.priceLabel),
        (label: 'Siklus', value: subscription.billingPeriod.label),
        (label: 'Status', value: subscription.status.label),
        ...switch (subscription.status) {
          SubscriptionStatus.active => [
            (
              label: 'Ditagih berikutnya',
              value: dueOf(subscription.nextPaymentDate),
            ),
            (
              label: 'Pengingat',
              value: reminderLabel(subscription.reminderDaysBefore),
            ),
          ],
          // TRIAL tanpa trialEndDate sudah ditolak SubscriptionListItem.from
          // di atas, jadi barisnya selalu ada.
          SubscriptionStatus.trial => [
            if (trialEndDate != null)
              (label: 'Trial berakhir', value: dueOf(trialEndDate)),
            // BR-06: pengingat trial selalu H-2 dan H-0.
            (label: 'Pengingat', value: '2 hari sebelum dan hari terakhir'),
          ],
          SubscriptionStatus.paused ||
          SubscriptionStatus.cancelled ||
          SubscriptionStatus.expired => const <DetailRow>[],
        },
        (label: 'Kategori', value: categoryName ?? 'Tanpa Kategori'),
      ],
    );
  }

  final Subscription subscription;

  /// Baris label–nilai, sesuai urutan tampil.
  final List<DetailRow> rows;

  /// `true` selama repository menghapus; tombol Hapus dinonaktifkan.
  final bool isDeleting;

  /// `true` selama repository menyimpan pembatalan trial; tombol trial
  /// dinonaktifkan.
  final bool isCancellingTrial;

  /// Tombol Ubah tidak ada untuk langganan tidak aktif: hanya bisa dilihat
  /// dan dihapus (US-06, tugas 5.2c).
  bool get canEdit => !subscription.status.isInactive;

  /// Tombol "Saya sudah membatalkan trial ini" hanya untuk TRIAL (BR-06).
  bool get canCancelTrial => subscription.status == SubscriptionStatus.trial;

  SubscriptionDetail copyWith({bool? isDeleting, bool? isCancellingTrial}) =>
      SubscriptionDetail(
        subscription: subscription,
        rows: rows,
        isDeleting: isDeleting ?? this.isDeleting,
        isCancellingTrial: isCancellingTrial ?? this.isCancellingTrial,
      );
}

/// Satu baris di layar detail, contoh `(label: 'Siklus', value: 'Bulanan')`.
typedef DetailRow = ({String label, String value});

/// ViewModel layar detail langganan [id] (US-05).
///
/// `build` mengikuti `watchAll`, jadi layar ikut berubah saat langganan
/// diubah, dan state menjadi `null` (tidak ditemukan) bila langganan itu
/// tidak ada atau sudah dihapus.
@riverpod
class SubscriptionDetailViewModel extends _$SubscriptionDetailViewModel {
  var _isDeleting = false;
  var _isCancellingTrial = false;

  @override
  Stream<SubscriptionDetail?> build(int id) async* {
    final today = ref.watch(todayProvider);
    final repository = ref.watch(subscriptionRepositoryProvider);
    final categories = await ref.watch(categoryRepositoryProvider).getAll();

    yield* repository
        .watchAll()
        .map((all) => all.where((s) => s.id == id).firstOrNull)
        // Selama menghapus, kiriman "sudah tidak ada" dilewati supaya layar
        // tidak sempat berganti ke "tidak ditemukan" sebelum ditutup.
        .where((subscription) => subscription != null || !_isDeleting)
        .map(
          (subscription) => subscription == null
              ? null
              : SubscriptionDetail.from(
                  subscription,
                  today: today,
                  categories: categories,
                ).copyWith(
                  isDeleting: _isDeleting,
                  isCancellingTrial: _isCancellingTrial,
                ),
        );
  }

  /// Menghapus langganan ini lewat repository (US-05 AC2).
  ///
  /// Mengembalikan `false` bila langganan belum dimuat, sedang dihapus, atau
  /// repository gagal menghapus.
  Future<bool> delete() async {
    final detail = state.value;
    if (detail == null || _isDeleting) return false;

    _isDeleting = true;
    state = AsyncData(detail.copyWith(isDeleting: true));
    // Tugas 6.2: pengingat terjadwal ikut dibatalkan di repository (BR-10).
    final result = await AsyncValue.guard(
      () => ref.read(subscriptionRepositoryProvider).delete(id),
    );
    if (result.hasError) {
      _isDeleting = false;
      if (ref.mounted) {
        state = AsyncData(state.value?.copyWith(isDeleting: false));
      }
    }
    return !result.hasError;
  }

  /// Tombol "Saya sudah membatalkan trial ini" (BR-06, US-12 AC4): TRIAL →
  /// CANCELLED lewat [TrialResolver.cancel], dengan `statusChangedAt` = hari
  /// ini dari `todayProvider` (BR-09).
  ///
  /// Langganan yang sudah CANCELLED tidak ditulis ulang (ketukan kedua), dan
  /// tetap mengembalikan `true`. Mengembalikan `false` bila langganan belum
  /// dimuat, sedang diproses, berstatus lain, atau repository gagal menyimpan.
  Future<bool> cancelTrial() async {
    final detail = state.value;
    if (detail == null || _isDeleting || _isCancellingTrial) return false;
    final subscription = detail.subscription;
    // Dicek di sini supaya TrialResolver.cancel tidak melempar ArgumentError.
    if (subscription.status != SubscriptionStatus.trial &&
        subscription.status != SubscriptionStatus.cancelled) {
      return false;
    }

    final cancelled = TrialResolver.cancel(
      subscription,
      today: ref.read(todayProvider),
    );
    // Sudah CANCELLED: TrialResolver mengembalikan objek yang sama.
    if (identical(cancelled, subscription)) return true;

    _isCancellingTrial = true;
    state = AsyncData(detail.copyWith(isCancellingTrial: true));
    // Tugas 6.2: pengingat trial ikut dibatalkan (BR-10).
    final result = await AsyncValue.guard(
      () => ref.read(subscriptionRepositoryProvider).update(cancelled),
    );
    _isCancellingTrial = false;
    if (ref.mounted) {
      state = AsyncData(state.value?.copyWith(isCancellingTrial: false));
    }
    return !result.hasError;
  }

  /// Membangun ulang detail setelah error.
  void retry() => ref.invalidateSelf();
}
