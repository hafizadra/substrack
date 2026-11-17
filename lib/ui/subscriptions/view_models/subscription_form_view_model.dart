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

/// Pilihan di form tambah/ubah langganan, selain teks nama dan biaya.
///
/// Teks nama dan biaya dipegang `TextEditingController` di layar dan baru
/// diserahkan ke [SubscriptionFormViewModel.save] saat disimpan. Di mode ubah,
/// layar mengisi controller sekali dari [initialName] dan [initialPriceText].
class SubscriptionFormState {
  const SubscriptionFormState({
    required this.categories,
    required this.today,
    required this.firstPaymentDate,
    this.original,
    this.billingPeriod = BillingPeriod.monthly,
    this.nextPaymentDate,
    this.paymentDateNeedsRepick = false,
    this.categoryId,
    this.reminderDaysBefore = 3,
    this.isSaving = false,
  });

  /// Kategori bawaan untuk dipilih; `categoryId == null` = Tanpa Kategori.
  final List<Category> categories;

  /// Langganan sebelum diubah; `null` = mode tambah.
  final Subscription? original;

  /// Hari ini saat form dibuka; dasar rentang tanggal tagihan (BR-13).
  final DateTime today;

  /// Batas awal tanggal tagihan berikutnya: hari ini. Di mode ubah, batas
  /// awal bisa tanggal lama yang sudah lewat (belum ada roll-forward sampai
  /// tugas 6.3), supaya date picker tetap bisa dibuka di tanggal lama itu.
  final DateTime firstPaymentDate;

  final BillingPeriod billingPeriod;

  /// `null` = belum dipilih; ditandai saat Simpan (US-02 AC1).
  final DateTime? nextPaymentDate;

  /// `true` bila tanggal dikosongkan karena siklus diganti dan tanggal lama
  /// keluar dari rentang (BR-13); layar meminta pengguna memilih ulang.
  final bool paymentDateNeedsRepick;
  final int? categoryId;

  /// `null` = pengingat mati (BR-04).
  final int? reminderDaysBefore;

  /// `true` selama repository menyimpan; tombol Simpan dinonaktifkan.
  final bool isSaving;

  // Tugas 5.1: tambah isTrial, trialStartDate, trialEndDate di sini.

  bool get isEditing => original != null;

  /// Batas akhir tanggal tagihan berikutnya: hari ini + 1 siklus (BR-13).
  ///
  /// Di mode ubah, tanggal lama yang lebih jauh (tersimpan sebelum BR-13)
  /// tetap boleh selama siklusnya belum diganti (keputusan 3.3c), supaya
  /// mengubah nama saja tidak memaksa memilih tanggal ulang.
  DateTime get lastPaymentDate {
    final last = BillingDateCalculator.nextPaymentDateRange(
      today,
      billingPeriod,
    ).last;
    final original = this.original;
    if (original != null &&
        original.billingPeriod == billingPeriod &&
        original.nextPaymentDate.isAfter(last)) {
      return original.nextPaymentDate;
    }
    return last;
  }

  /// `true` bila [date] ada di antara [firstPaymentDate] dan
  /// [lastPaymentDate], kedua ujungnya termasuk (BR-13).
  bool isPaymentDateAllowed(DateTime date) =>
      !date.isBefore(firstPaymentDate) && !date.isAfter(lastPaymentDate);

  /// Langganan TRIAL belum bisa diubah sampai tugas 5.1, karena form belum
  /// punya kolom trial dan biaya TRIAL harus sama dengan harga setelah trial
  /// (BR-06). Tombol Ubah di detail disembunyikan; ini menjaga deep link.
  // Tugas 5.1: hapus batasan ini.
  bool get isTrialLocked => original?.status == SubscriptionStatus.trial;

  /// Isi awal kolom nama; kosong di mode tambah.
  String get initialName => original?.name ?? '';

  /// Isi awal kolom biaya, sudah bertitik (`54.990`), karena formatter kolom
  /// hanya berjalan saat pengguna mengetik.
  String get initialPriceText => switch (original) {
    final original? => formatIdrInput(original.priceIdr),
    null => '',
  };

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
    bool? paymentDateNeedsRepick,
    int? Function()? categoryId,
    int? Function()? reminderDaysBefore,
    bool? isSaving,
  }) {
    return SubscriptionFormState(
      categories: categories ?? this.categories,
      original: original,
      today: today,
      firstPaymentDate: firstPaymentDate,
      billingPeriod: billingPeriod ?? this.billingPeriod,
      nextPaymentDate: nextPaymentDate != null
          ? nextPaymentDate()
          : this.nextPaymentDate,
      paymentDateNeedsRepick:
          paymentDateNeedsRepick ?? this.paymentDateNeedsRepick,
      categoryId: categoryId != null ? categoryId() : this.categoryId,
      reminderDaysBefore: reminderDaysBefore != null
          ? reminderDaysBefore()
          : this.reminderDaysBefore,
      isSaving: isSaving ?? this.isSaving,
    );
  }
}

/// ViewModel form tambah (US-02) dan ubah (US-05 AC1) langganan.
///
/// Family dengan parameter [id]: `null` = tambah, angka = ubah langganan itu.
/// `build` memuat kategori (dan langganan di mode ubah), jadi state awalnya
/// loading. Hasil `null` berarti langganan yang diubah tidak ditemukan.
/// Setelah itu setiap pilihan pengguna menjadi state baru lewat method
/// `set...`.
@riverpod
class SubscriptionFormViewModel extends _$SubscriptionFormViewModel {
  @override
  Future<SubscriptionFormState?> build(int? id) async {
    final today = ref.watch(todayProvider);
    final categories = await ref.watch(categoryRepositoryProvider).getAll();
    if (id == null) {
      return SubscriptionFormState(
        categories: categories,
        today: today,
        firstPaymentDate: today,
      );
    }

    final original = await ref
        .watch(subscriptionRepositoryProvider)
        .getById(id);
    if (original == null) return null;
    final date = original.nextPaymentDate;
    return SubscriptionFormState(
      categories: categories,
      original: original,
      today: today,
      // Date picker gagal bila tanggal awalnya di luar rentang. Batas akhir
      // untuk tanggal lama diatur getter lastPaymentDate.
      firstPaymentDate: date.isBefore(today) ? date : today,
      billingPeriod: original.billingPeriod,
      nextPaymentDate: date,
      categoryId: original.categoryId,
      reminderDaysBefore: original.reminderDaysBefore,
    );
  }

  /// Form yang sudah dimuat. Method `set...` dan [save] hanya dipanggil dari
  /// form yang tampil, jadi `null` (tidak ditemukan) di sini adalah bug.
  SubscriptionFormState get _form {
    final form = state.requireValue;
    if (form == null) throw StateError('Langganan tidak ditemukan');
    return form;
  }

  /// Mengganti siklus. Bila pengingat yang dipilih tidak valid lagi untuk
  /// siklus baru (BR-04, misalnya 7 hari untuk mingguan), pengingat diganti
  /// ke pilihan valid terbesar yang lebih kecil, atau mati bila tidak ada.
  /// Bila tanggal tagihan keluar dari rentang siklus baru (BR-13), tanggal
  /// dikosongkan dan [SubscriptionFormState.paymentDateNeedsRepick] diisi.
  void setBillingPeriod(BillingPeriod period) {
    final form = _form;
    var days = form.reminderDaysBefore;
    // `null` (mati) selalu valid, jadi hanya angka yang perlu diganti.
    if (days != null && !ReminderPlanner.isValidReminderDays(days, period)) {
      final current = days;
      days = ReminderPlanner.allowedDays.reversed
          .where((d) => d < current)
          .where((d) => ReminderPlanner.isValidReminderDays(d, period))
          .firstOrNull;
    }
    final next = form.copyWith(
      billingPeriod: period,
      reminderDaysBefore: () => days,
    );
    final date = next.nextPaymentDate;
    state = AsyncData(
      date != null && !next.isPaymentDateAllowed(date)
          ? next.copyWith(
              nextPaymentDate: () => null,
              paymentDateNeedsRepick: true,
            )
          : next,
    );
  }

  /// Melempar [ArgumentError] bila [date] di luar rentang siklus yang
  /// dipilih (BR-13); date picker sudah membatasinya.
  void setNextPaymentDate(DateTime date) {
    final form = _form;
    if (!form.isPaymentDateAllowed(date)) {
      throw ArgumentError.value(date, 'date', 'di luar rentang siklus ini');
    }
    state = AsyncData(
      form.copyWith(nextPaymentDate: () => date, paymentDateNeedsRepick: false),
    );
  }

  /// `null` = Tanpa Kategori (US-02 AC5).
  void setCategory(int? categoryId) {
    state = AsyncData(_form.copyWith(categoryId: () => categoryId));
  }

  /// `null` = pengingat mati. Melempar [ArgumentError] bila [days] tidak
  /// valid untuk siklus yang dipilih (BR-04).
  void setReminderDays(int? days) {
    final form = _form;
    if (!ReminderPlanner.isValidReminderDays(days, form.billingPeriod)) {
      throw ArgumentError.value(days, 'days', 'tidak valid untuk siklus ini');
    }
    state = AsyncData(form.copyWith(reminderDaysBefore: () => days));
  }

  /// Mode tambah: menyimpan langganan baru dengan status ACTIVE. Mode ubah:
  /// menyimpan perubahan lewat `update`.
  ///
  /// Layar harus sudah memvalidasi form; input yang tetap tidak valid
  /// (nama kosong, biaya salah, tanggal belum dipilih) melempar
  /// [ArgumentError], dan langganan TRIAL melempar [StateError]
  /// ([SubscriptionFormState.isTrialLocked]). Mengembalikan `false` bila
  /// repository gagal menyimpan.
  Future<bool> save({required String name, required String priceText}) async {
    final form = _form;
    if (form.isSaving) return false;
    if (form.isTrialLocked) {
      throw StateError('Langganan trial belum bisa diubah');
    }

    final original = form.original;
    final subscription = _buildSubscription(form, name, priceText);
    state = AsyncData(form.copyWith(isSaving: true));
    final repository = ref.read(subscriptionRepositoryProvider);
    // AsyncValue.guard mengubah exception dari repository menjadi
    // AsyncError, sehingga layar bisa menampilkan pesan gagal.
    final result = await AsyncValue.guard(
      () => original == null
          ? repository.add(subscription)
          // Tugas 6.2: jadwalkan ulang pengingat setelah diubah (US-05 AC4).
          : repository.update(subscription),
    );
    if (ref.mounted) state = AsyncData(form.copyWith(isSaving: false));
    return result.hasValue;
  }

  /// Membangun ulang form setelah data gagal dimuat.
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

    final original = form.original;
    if (original != null) {
      return _updatedSubscription(original, form, name, priceIdr, date);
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

  /// [original] dengan isi form. Status, field trial, `isConverted`,
  /// `createdAt`, dan `statusChangedAt` tidak diubah (BR-09: statusChangedAt
  /// hanya berubah bila status berubah, dan form ini tidak mengubah status).
  Subscription _updatedSubscription(
    Subscription original,
    SubscriptionFormState form,
    String name,
    int priceIdr,
    DateTime date,
  ) {
    // BR-03: anchor hanya dihitung ulang bila tanggal atau siklus berubah.
    // Contoh: billingDay 31 yang sedang jatuh 28 Feb harus tetap 31, bukan 28.
    final anchorChanged =
        date != original.nextPaymentDate ||
        form.billingPeriod != original.billingPeriod;
    final anchor = anchorChanged
        ? BillingDateCalculator.anchorOf(date, form.billingPeriod)
        : (
            billingDay: original.billingDay,
            billingMonth: original.billingMonth,
          );
    // updatedAt diisi ulang oleh repository.
    return original.copyWith(
      name: name.trim(),
      priceIdr: priceIdr,
      billingPeriod: form.billingPeriod,
      billingDay: anchor.billingDay,
      billingMonth: () => anchor.billingMonth,
      nextPaymentDate: date,
      categoryId: () => form.categoryId,
      reminderDaysBefore: () => form.reminderDaysBefore,
    );
  }
}
