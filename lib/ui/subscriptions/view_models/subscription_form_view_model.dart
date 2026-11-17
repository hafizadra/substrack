import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../domain/logic/billing_date_calculator.dart';
import '../../../domain/logic/reminder_planner.dart';
import '../../../domain/models/billing_period.dart';
import '../../../domain/models/category.dart';
import '../../../domain/models/subscription.dart';
import '../../../domain/models/subscription_status.dart';
import '../../../utils/currency_format.dart';
import '../../core/today_provider.dart';

part 'subscription_form_view_model.g.dart';

/// Panjang maksimal nama langganan (sama dengan CHECK di tabel).
const maxSubscriptionNameLength = 100;

/// Validator kolom nama untuk `TextFormField`: `null` bila valid (US-02 AC1).
String? validateSubscriptionName(String? input) {
  final name = input?.trim() ?? '';
  if (name.isEmpty) return 'Nama wajib diisi';
  if (name.length > maxSubscriptionNameLength) {
    return 'Maksimal $maxSubscriptionNameLength karakter';
  }
  return null;
}

/// Pilihan di form tambah langganan, selain teks nama dan biaya.
///
/// Teks nama dan biaya dipegang `TextEditingController` di layar dan baru
/// diserahkan ke [SubscriptionFormViewModel.save] saat disimpan.
class SubscriptionFormState {
  const SubscriptionFormState({
    required this.categories,
    required this.firstPaymentDate,
    required this.lastPaymentDate,
    this.billingPeriod = BillingPeriod.monthly,
    this.nextPaymentDate,
    this.categoryId,
    this.reminderDaysBefore = 3,
    this.isSaving = false,
  });

  /// Kategori bawaan untuk dipilih; `categoryId == null` = Tanpa Kategori.
  final List<Category> categories;

  /// Rentang tanggal tagihan berikutnya yang boleh dipilih: hari ini sampai
  /// 5 tahun ke depan.
  final DateTime firstPaymentDate;
  final DateTime lastPaymentDate;

  final BillingPeriod billingPeriod;

  /// `null` = belum dipilih; ditandai saat Simpan (US-02 AC1).
  final DateTime? nextPaymentDate;
  final int? categoryId;

  /// `null` = pengingat mati (BR-04).
  final int? reminderDaysBefore;

  /// `true` selama repository menyimpan; tombol Simpan dinonaktifkan.
  final bool isSaving;

  // Tugas 5.1: tambah isTrial, trialStartDate, trialEndDate di sini.

  /// Pilihan pengingat yang valid untuk [billingPeriod] (BR-04), diakhiri
  /// `null` (mati). Contoh: mingguan hanya [1, 3, null].
  List<int?> get reminderOptions => [
    for (final days in ReminderPlanner.allowedDays)
      if (ReminderPlanner.isValidReminderDays(days, billingPeriod)) days,
    null,
  ];

  SubscriptionFormState copyWith({
    List<Category>? categories,
    BillingPeriod? billingPeriod,
    DateTime? Function()? nextPaymentDate,
    int? Function()? categoryId,
    int? Function()? reminderDaysBefore,
    bool? isSaving,
  }) {
    return SubscriptionFormState(
      categories: categories ?? this.categories,
      firstPaymentDate: firstPaymentDate,
      lastPaymentDate: lastPaymentDate,
      billingPeriod: billingPeriod ?? this.billingPeriod,
      nextPaymentDate: nextPaymentDate != null
          ? nextPaymentDate()
          : this.nextPaymentDate,
      categoryId: categoryId != null ? categoryId() : this.categoryId,
      reminderDaysBefore: reminderDaysBefore != null
          ? reminderDaysBefore()
          : this.reminderDaysBefore,
      isSaving: isSaving ?? this.isSaving,
    );
  }
}

/// ViewModel form tambah langganan (US-02).
///
/// `build` memuat kategori, jadi state awalnya loading. Setelah itu setiap
/// pilihan pengguna menjadi state baru lewat method `set...`.
@riverpod
class SubscriptionFormViewModel extends _$SubscriptionFormViewModel {
  @override
  Future<SubscriptionFormState> build() async {
    final today = ref.watch(todayProvider);
    final categories = await ref.watch(categoryRepositoryProvider).getAll();
    return SubscriptionFormState(
      categories: categories,
      firstPaymentDate: today,
      lastPaymentDate: DateTime.utc(today.year + 5, today.month, today.day),
    );
  }

  /// Mengganti siklus. Bila pengingat yang dipilih tidak valid lagi untuk
  /// siklus baru (BR-04, misalnya 7 hari untuk mingguan), pengingat diganti
  /// ke pilihan valid terbesar yang lebih kecil, atau mati bila tidak ada.
  void setBillingPeriod(BillingPeriod period) {
    final form = state.requireValue;
    var days = form.reminderDaysBefore;
    // `null` (mati) selalu valid, jadi hanya angka yang perlu diganti.
    if (days != null && !ReminderPlanner.isValidReminderDays(days, period)) {
      final current = days;
      days = ReminderPlanner.allowedDays.reversed
          .where((d) => d < current)
          .where((d) => ReminderPlanner.isValidReminderDays(d, period))
          .firstOrNull;
    }
    state = AsyncData(
      form.copyWith(billingPeriod: period, reminderDaysBefore: () => days),
    );
  }

  void setNextPaymentDate(DateTime date) {
    state = AsyncData(state.requireValue.copyWith(nextPaymentDate: () => date));
  }

  /// `null` = Tanpa Kategori (US-02 AC5).
  void setCategory(int? categoryId) {
    state = AsyncData(
      state.requireValue.copyWith(categoryId: () => categoryId),
    );
  }

  /// `null` = pengingat mati. Melempar [ArgumentError] bila [days] tidak
  /// valid untuk siklus yang dipilih (BR-04).
  void setReminderDays(int? days) {
    final form = state.requireValue;
    if (!ReminderPlanner.isValidReminderDays(days, form.billingPeriod)) {
      throw ArgumentError.value(days, 'days', 'tidak valid untuk siklus ini');
    }
    state = AsyncData(form.copyWith(reminderDaysBefore: () => days));
  }

  /// Menyimpan langganan baru dengan status ACTIVE lewat repository.
  ///
  /// Layar harus sudah memvalidasi form; input yang tetap tidak valid
  /// (nama kosong, biaya salah, tanggal belum dipilih) melempar
  /// [ArgumentError]. Mengembalikan `false` bila repository gagal menyimpan.
  Future<bool> save({required String name, required String priceText}) async {
    final form = state.requireValue;
    if (form.isSaving) return false;

    final subscription = _buildSubscription(form, name, priceText);
    state = AsyncData(form.copyWith(isSaving: true));
    // AsyncValue.guard mengubah exception dari repository menjadi
    // AsyncError, sehingga layar bisa menampilkan pesan gagal.
    final result = await AsyncValue.guard(
      () => ref.read(subscriptionRepositoryProvider).add(subscription),
    );
    if (ref.mounted) state = AsyncData(form.copyWith(isSaving: false));
    return result.hasValue;
  }

  /// Membangun ulang form setelah kategori gagal dimuat.
  void retry() => ref.invalidateSelf();

  Subscription _buildSubscription(
    SubscriptionFormState form,
    String name,
    String priceText,
  ) {
    final nameError = validateSubscriptionName(name);
    if (nameError != null) throw ArgumentError.value(name, 'name', nameError);
    final priceError = validateIdr(priceText);
    final priceIdr = parseIdr(priceText);
    if (priceError != null || priceIdr == null) {
      throw ArgumentError.value(priceText, 'priceText', priceError);
    }
    final date = form.nextPaymentDate;
    if (date == null) {
      throw ArgumentError('Tanggal tagihan berikutnya belum dipilih');
    }

    // BR-03: anchor tanggal tagihan dari tanggal yang dipilih.
    final anchor = BillingDateCalculator.anchorOf(date, form.billingPeriod);
    // createdAt/updatedAt wajib di model, tetapi diisi ulang oleh repository.
    final now = DateTime.now();
    return Subscription(
      name: name.trim(),
      priceIdr: priceIdr,
      billingPeriod: form.billingPeriod,
      billingDay: anchor.billingDay,
      billingMonth: anchor.billingMonth,
      nextPaymentDate: date,
      status: SubscriptionStatus.active,
      statusChangedAt: ref.read(todayProvider),
      categoryId: form.categoryId,
      reminderDaysBefore: form.reminderDaysBefore,
      createdAt: now,
      updatedAt: now,
    );
  }
}
