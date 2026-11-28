import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../domain/date_only.dart';
import '../../../domain/logic/billing_date_calculator.dart';
import '../../../domain/logic/reminder_planner.dart';
import '../../../domain/logic/trial_resolver.dart';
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

/// Satu pilihan cepat tanggal di form (tugas 7.5 R2): [date] = tanggal dasar
/// + [days] hari.
typedef DateQuickPick = ({int days, DateTime date});

/// Jarak pilihan cepat tanggal tagihan berikutnya, dari hari ini.
const paymentQuickPickDays = [7, 30];

/// Jarak pilihan cepat tanggal berakhir trial, dari tanggal mulai trial.
const trialEndQuickPickDays = [7, 14, 30];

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
    this.defaultReminderDays = 3,
    this.isReminderChosen = false,
    this.isTrial = false,
    this.trialStartDate,
    this.trialEndDate,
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

  /// `null` = pengingat mati (BR-04). Untuk TRIAL tidak ditampilkan di form
  /// (pengingat trial selalu H-2 dan H-0, BR-06), tetapi tetap disimpan
  /// supaya pengingat tagihan langsung berjalan setelah konversi.
  final int? reminderDaysBefore;

  /// Jarak pengingat bawaan dari layar Pengaturan saat form dibuka; `null` =
  /// mati (tugas 6.4b). Hanya dipakai di mode tambah, selama
  /// [isReminderChosen] masih `false`.
  final int? defaultReminderDays;

  /// `true` setelah pengguna memilih pengingat sendiri, dan selalu `true` di
  /// mode ubah. Selama `false`, [reminderDaysBefore] dihitung ulang dari
  /// [defaultReminderDays] setiap siklus diganti, sehingga bawaan 7 menjadi
  /// 3 di mingguan lalu kembali 7 di bulanan (BR-04).
  final bool isReminderChosen;

  /// `true` = toggle "Free trial" aktif; disimpan sebagai TRIAL (US-12 AC1).
  /// Hanya bisa diganti di mode tambah; di mode ubah mengikuti status asli.
  final bool isTrial;

  /// Bawaan hari ini di mode tambah.
  final DateTime? trialStartDate;

  /// `null` = belum dipilih; ditandai saat Simpan.
  final DateTime? trialEndDate;

  /// `true` selama repository menyimpan; tombol Simpan dinonaktifkan.
  final bool isSaving;

  bool get isEditing => original != null;

  /// Langganan tidak aktif (PAUSED, CANCELLED, EXPIRED) hanya bisa dilihat
  /// dan dihapus (US-06, tugas 5.2c); datanya hanya berubah lewat alur
  /// aktifkan kembali (rilis 2). Tombol Ubah di detail disembunyikan; ini
  /// menjaga form yang dibuka lewat alamat langsung.
  bool get isInactiveLocked => original?.status.isInactive ?? false;

  /// Batas awal tanggal mulai trial: hari ini − 1 tahun (BR-06). Di mode
  /// ubah diperlebar bila tanggal lama lebih awal, seperti keputusan 3.3c.
  DateTime get firstTrialStartDate =>
      _earlier(_oneYearBefore(today), original?.trialStartDate);

  /// Batas akhir tanggal mulai trial: hari ini (BR-06).
  DateTime get lastTrialStartDate => _later(today, original?.trialStartDate);

  /// Batas awal tanggal berakhir trial: hari ini (BR-06). Di mode ubah,
  /// trial yang sudah lewat tetapi belum dikonversi tetap bisa dibuka.
  DateTime get firstTrialEndDate => _earlier(today, original?.trialEndDate);

  /// Batas akhir tanggal berakhir trial: hari ini + 1 tahun (BR-06).
  DateTime get lastTrialEndDate => _later(
    BillingDateCalculator.nextPaymentDateRange(
      today,
      BillingPeriod.yearly,
    ).last,
    original?.trialEndDate,
  );

  /// `true` bila [date] ada di rentang tanggal mulai trial (BR-06).
  bool isTrialStartDateAllowed(DateTime date) =>
      !date.isBefore(firstTrialStartDate) && !date.isAfter(lastTrialStartDate);

  /// `true` bila [date] ada di rentang tanggal berakhir trial (BR-06).
  bool isTrialEndDateAllowed(DateTime date) =>
      !date.isBefore(firstTrialEndDate) && !date.isAfter(lastTrialEndDate);

  /// `false` bila tanggal berakhir lebih awal dari tanggal mulai (US-12 AC5).
  /// `true` selama salah satunya belum dipilih; itu ditandai terpisah.
  bool get isTrialPeriodValid {
    final start = trialStartDate;
    final end = trialEndDate;
    if (start == null || end == null) return true;
    return TrialResolver.isValidTrialPeriod(start, end);
  }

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

  /// Pilihan cepat tanggal tagihan: hari ini + [paymentQuickPickDays].
  /// Hanya yang lolos [isPaymentDateAllowed] (BR-13), jadi di siklus
  /// mingguan "30 hari lagi" tidak ada.
  List<DateQuickPick> get paymentQuickPicks =>
      _quickPicks(today, paymentQuickPickDays, isPaymentDateAllowed);

  /// Pilihan cepat tanggal berakhir trial: tanggal mulai +
  /// [trialEndQuickPickDays]. Hanya yang lolos [isTrialEndDateAllowed] dan
  /// tidak sebelum tanggal mulai (BR-06, US-12 AC5); kosong bila tanggal
  /// mulai belum dipilih.
  List<DateQuickPick> get trialEndQuickPicks {
    final start = trialStartDate;
    if (start == null) return const [];
    return _quickPicks(
      start,
      trialEndQuickPickDays,
      (date) =>
          isTrialEndDateAllowed(date) &&
          TrialResolver.isValidTrialPeriod(start, date),
    );
  }

  /// Isi awal kolom nama; kosong di mode tambah.
  String get initialName => original?.name ?? '';

  /// Isi awal kolom biaya, sudah bertitik (`54.990`), karena formatter kolom
  /// hanya berjalan saat pengguna mengetik.
  /// Untuk TRIAL isinya harga setelah trial, yang sama dengan `priceIdr`
  /// (BR-06).
  String get initialPriceText => switch (original) {
    final original? => formatIdrInput(
      original.priceAfterTrialIdr ?? original.priceIdr,
    ),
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
    bool? isReminderChosen,
    bool? isTrial,
    DateTime? Function()? trialStartDate,
    DateTime? Function()? trialEndDate,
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
      defaultReminderDays: defaultReminderDays,
      isReminderChosen: isReminderChosen ?? this.isReminderChosen,
      isTrial: isTrial ?? this.isTrial,
      trialStartDate: trialStartDate != null
          ? trialStartDate()
          : this.trialStartDate,
      trialEndDate: trialEndDate != null ? trialEndDate() : this.trialEndDate,
      isSaving: isSaving ?? this.isSaving,
    );
  }

  /// [date] − 1 tahun, dipotong ke hari terakhir bulan seperti BR-03:
  /// 29 Feb 2028 → 28 Feb 2027.
  static DateTime _oneYearBefore(DateTime date) {
    final lastDay = DateTime.utc(date.year - 1, date.month + 1, 0).day;
    return DateTime.utc(
      date.year - 1,
      date.month,
      date.day > lastDay ? lastDay : date.day,
    );
  }

  static List<DateQuickPick> _quickPicks(
    DateTime from,
    List<int> daysList,
    bool Function(DateTime date) isAllowed,
  ) => [
    for (final days in daysList)
      if (dateOnly(from.add(Duration(days: days))) case final date
          when isAllowed(date))
        (days: days, date: date),
  ];

  static DateTime _earlier(DateTime date, DateTime? other) =>
      other != null && other.isBefore(date) ? other : date;

  static DateTime _later(DateTime date, DateTime? other) =>
      other != null && other.isAfter(date) ? other : date;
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
    // Dibaca sekali saat form dibuka (bukan watch): bila tanggal berganti
    // saat aplikasi di-resume, form tidak dibangun ulang dan isiannya tidak
    // hilang (tugas 5.3).
    final today = ref.read(todayProvider);
    final categories = await ref.watch(categoryRepositoryProvider).getAll();
    if (id == null) {
      // Pengingat bawaan (tugas 6.4b) ditunggu di sini, sebelum state
      // pertama ada. Selama itu form masih loading dan method `set...` tidak
      // bisa dipanggil, jadi nilai bawaan tidak pernah menimpa pilihan
      // pengguna. Dibaca sekali (bukan watch), seperti hari ini.
      final defaultDays = await ref
          .read(settingsServiceProvider)
          .defaultReminderDays();
      const period = BillingPeriod.monthly;
      return SubscriptionFormState(
        categories: categories,
        today: today,
        firstPaymentDate: today,
        billingPeriod: period,
        // BR-04: bawaan 7 tetap disesuaikan, walaupun bulanan menerimanya.
        reminderDaysBefore: ReminderPlanner.adjustReminderDays(
          defaultDays,
          period,
        ),
        defaultReminderDays: defaultDays,
        trialStartDate: today,
      );
    }

    final original = await ref
        .watch(subscriptionRepositoryProvider)
        .getById(id);
    if (original == null) return null;
    if (original.status == SubscriptionStatus.trial) {
      // nextPaymentDate TRIAL diturunkan dari trialEndDate saat disimpan,
      // jadi kolom tanggal tagihan tidak diisi.
      return SubscriptionFormState(
        categories: categories,
        original: original,
        today: today,
        firstPaymentDate: today,
        billingPeriod: original.billingPeriod,
        categoryId: original.categoryId,
        reminderDaysBefore: original.reminderDaysBefore,
        isReminderChosen: true,
        isTrial: true,
        trialStartDate: original.trialStartDate,
        trialEndDate: original.trialEndDate,
      );
    }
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
      isReminderChosen: true,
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
  /// Selama pengguna belum memilih pengingat sendiri, penyesuaian itu
  /// dihitung dari pengingat bawaan, sehingga bisa kembali ke bawaan (6.4b).
  /// Bila tanggal tagihan keluar dari rentang siklus baru (BR-13), tanggal
  /// dikosongkan dan [SubscriptionFormState.paymentDateNeedsRepick] diisi.
  void setBillingPeriod(BillingPeriod period) {
    final form = _form;
    final days = ReminderPlanner.adjustReminderDays(
      form.isReminderChosen
          ? form.reminderDaysBefore
          : form.defaultReminderDays,
      period,
    );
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

  /// Toggle "Free trial" (US-12 AC1). Melempar [StateError] di mode ubah:
  /// status ACTIVE ↔ TRIAL tidak diganti lewat form ini.
  void setTrial(bool isTrial) {
    final form = _form;
    if (form.isEditing) {
      throw StateError('Toggle free trial terkunci di mode ubah');
    }
    state = AsyncData(form.copyWith(isTrial: isTrial));
  }

  /// Melempar [ArgumentError] bila [date] di luar rentang (BR-06); date
  /// picker sudah membatasinya.
  void setTrialStartDate(DateTime date) {
    final form = _form;
    if (!form.isTrialStartDateAllowed(date)) {
      throw ArgumentError.value(date, 'date', 'di luar rentang mulai trial');
    }
    state = AsyncData(form.copyWith(trialStartDate: () => date));
  }

  /// Melempar [ArgumentError] bila [date] di luar rentang (BR-06); date
  /// picker sudah membatasinya.
  void setTrialEndDate(DateTime date) {
    final form = _form;
    if (!form.isTrialEndDateAllowed(date)) {
      throw ArgumentError.value(date, 'date', 'di luar rentang akhir trial');
    }
    state = AsyncData(form.copyWith(trialEndDate: () => date));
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
    state = AsyncData(
      form.copyWith(reminderDaysBefore: () => days, isReminderChosen: true),
    );
  }

  /// Mode tambah: menyimpan langganan baru dengan status ACTIVE, atau TRIAL
  /// bila toggle "Free trial" aktif. Mode ubah: menyimpan perubahan lewat
  /// `update`. Untuk TRIAL, [priceText] adalah harga setelah trial.
  ///
  /// Layar harus sudah memvalidasi form; input yang tetap tidak valid
  /// (nama kosong, biaya salah, tanggal belum dipilih, tanggal berakhir
  /// trial sebelum tanggal mulai) melempar [ArgumentError], dan langganan
  /// tidak aktif melempar [StateError]
  /// ([SubscriptionFormState.isInactiveLocked]). Mengembalikan `false` bila
  /// repository gagal menyimpan.
  Future<bool> save({required String name, required String priceText}) async {
    final form = _form;
    if (form.isSaving) return false;
    if (form.isInactiveLocked) {
      throw StateError('Langganan tidak aktif tidak bisa diubah');
    }

    final original = form.original;
    final subscription = _buildSubscription(form, name, priceText);
    state = AsyncData(form.copyWith(isSaving: true));
    // BR-07: izin diminta sebelum menyimpan, supaya di iOS pengingat baru
    // dijadwalkan setelah dialog dijawab. Penolakan tidak menghentikan
    // penyimpanan; hasilnya tidak dipakai di sini (banner dashboard, 6.4a).
    if (ReminderPlanner.hasReminders(subscription)) {
      await ref
          .read(notificationPermissionServiceProvider)
          .requestPermissionOnce();
    }
    final repository = ref.read(subscriptionRepositoryProvider);
    // AsyncValue.guard mengubah exception dari repository menjadi
    // AsyncError, sehingga layar bisa menampilkan pesan gagal.
    final result = await AsyncValue.guard(
      () => original == null
          ? repository.add(subscription)
          // Repository menjadwalkan ulang pengingat (US-05 AC4).
          : repository.update(subscription),
    );
    if (original == null && result.hasValue) {
      // Penanda petunjuk Dashboard kosong (tugas 7.5b). Langganan sudah
      // tersimpan, jadi kegagalan menulis penanda diabaikan: simpan tetap
      // berhasil dan pengguna tidak tertahan di form. Dashboard mengisi
      // penanda lagi saat melihat ada langganan.
      await AsyncValue.guard(
        () => ref.read(settingsServiceProvider).markSubscriptionSaved(),
      );
    }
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
    if (form.isTrial) return _trialSubscription(form, name.trim(), priceIdr);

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

  /// TRIAL baru, atau [SubscriptionFormState.original] TRIAL yang diubah
  /// (BR-06). `priceIdr` sama dengan harga setelah trial (keputusan 2.2), dan
  /// `nextPaymentDate` serta anchor diturunkan dari `trialEndDate`, sehingga
  /// konversi (BR-06) dan roll-forward (BR-03) mulai dari tanggal itu.
  Subscription _trialSubscription(
    SubscriptionFormState form,
    String name,
    int priceAfterTrialIdr,
  ) {
    final start = form.trialStartDate;
    final end = form.trialEndDate;
    if (start == null || end == null) {
      throw ArgumentError('Tanggal mulai dan berakhir trial belum dipilih');
    }
    // US-12 AC5: tanggal berakhir tidak boleh lebih awal dari tanggal mulai.
    if (!TrialResolver.isValidTrialPeriod(start, end)) {
      throw ArgumentError.value(end, 'trialEndDate', 'sebelum tanggal mulai');
    }
    final anchor = BillingDateCalculator.anchorOf(end, form.billingPeriod);

    final original = form.original;
    if (original != null) {
      // Status dan statusChangedAt tidak diubah (BR-09); updatedAt diisi
      // ulang oleh repository.
      return original.copyWith(
        name: name,
        priceIdr: priceAfterTrialIdr,
        priceAfterTrialIdr: () => priceAfterTrialIdr,
        billingPeriod: form.billingPeriod,
        billingDay: anchor.billingDay,
        billingMonth: () => anchor.billingMonth,
        nextPaymentDate: end,
        trialStartDate: () => start,
        trialEndDate: () => end,
        categoryId: () => form.categoryId,
        reminderDaysBefore: () => form.reminderDaysBefore,
      );
    }

    // createdAt/updatedAt wajib di model, tetapi diisi ulang oleh repository.
    final now = DateTime.now();
    return Subscription(
      name: name,
      priceIdr: priceAfterTrialIdr,
      billingPeriod: form.billingPeriod,
      billingDay: anchor.billingDay,
      billingMonth: anchor.billingMonth,
      nextPaymentDate: end,
      status: SubscriptionStatus.trial,
      statusChangedAt: ref.read(todayProvider),
      categoryId: form.categoryId,
      reminderDaysBefore: form.reminderDaysBefore,
      trialStartDate: start,
      trialEndDate: end,
      priceAfterTrialIdr: priceAfterTrialIdr,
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
