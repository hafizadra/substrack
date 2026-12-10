// Salinan aturan validasi langganan `substrack-api` untuk test (tugas B.3.2,
// pemeriksaan R4; dipakai ulang server palsu di B.3.3 dan B.3.7).
//
// Sumber: substrack-api commit 8a3779d997b522c63a9c5c495e6421ace0a89ce3
// - src/main/java/com/hafizadra/substrack/api/subscription/SubscriptionCreateRequest.java
//   (anotasi kolom, pola clientRef, trim nama)
// - src/main/java/com/hafizadra/substrack/api/subscription/SubscriptionUpdateRequest.java
//   (anotasi sama + version)
// - src/main/java/com/hafizadra/substrack/api/subscription/SubscriptionRules.java
//   (teks pesan, `periksa`: aturan antarkolom BR-03, BR-04, BR-06, US-12 AC5)
// - src/main/java/com/hafizadra/substrack/api/subscription/SubscriptionService.java
//   (`validasi`: keberadaan kategori dan katalog)
// - src/main/resources/db/migration/V1__init.sql (CHECK chk_subscriptions_*;
//   semuanya sudah tercakup aturan di atas)
//
// Bila salah satu file itu berubah di server, bandingkan ulang dan perbarui
// hash di atas. Salinan ini dicek terhadap contoh server di
// test/data/api/subscription_server_rules_test.dart.

const nameRequired = 'Nama wajib diisi';
const nameTooLong = 'Nama maksimal 100 karakter';
const priceRequired = 'Biaya wajib diisi';
const priceRange = 'Biaya harus antara Rp1 dan Rp100.000.000.';
const priceAfterTrialRange =
    'Harga setelah trial harus antara Rp1 dan Rp100.000.000.';
const periodRequired = 'Siklus tagihan wajib diisi';
const billingDayRequired = 'Tanggal tagihan wajib diisi';
const billingDayRange = 'Tanggal tagihan harus antara 1 dan 31.';
const billingMonthRange = 'Bulan tagihan harus antara 1 dan 12.';
const billingMonthRequiredYearly =
    'Bulan tagihan wajib diisi untuk siklus tahunan.';
const billingMonthOnlyYearly = 'Bulan tagihan hanya untuk siklus tahunan.';
const nextPaymentRequired = 'Tanggal tagihan berikutnya wajib diisi';
const statusRequired = 'Status wajib diisi';
const statusChangedAtRequired = 'Tanggal perubahan status wajib diisi';
const reminderChoices =
    'Pengingat hanya boleh 1, 3, atau 7 hari sebelum, atau dimatikan.';
const reminderWeekly =
    'Untuk siklus mingguan, pengingat hanya boleh 1 atau 3 hari sebelum.';
const trialStartRequired = 'Tanggal mulai trial wajib diisi untuk free trial.';
const trialEndRequired = 'Tanggal berakhir trial wajib diisi untuk free trial.';
const trialPriceRequired = 'Harga setelah trial wajib diisi untuk free trial.';
const trialPriceSame =
    'Untuk free trial, biaya harus sama dengan harga setelah trial.';
const trialRange = 'Tanggal berakhir trial tidak boleh sebelum tanggal mulai.';
const categoryMissing = 'Kategori tidak ditemukan.';
const catalogMissing = 'Layanan katalog tidak ditemukan.';
const clientRefFormat =
    "clientRef hanya boleh huruf, angka, '-' dan '_', maksimal 64 karakter.";
const versionRequired = 'Versi wajib diisi';
const versionRange = 'Versi tidak boleh negatif.';

/// Pengganti pesan Jackson untuk nilai bertipe salah (server:
/// `GlobalExceptionHandler.pesanTipe`). Teks aslinya tidak disalin; yang
/// penting kolomnya ditolak.
const wrongType = '(tipe salah)';

/// ID seed server `V2__seed.sql`: 6 kategori, 25 layanan katalog.
final seedCategoryIds = {for (var i = 1; i <= 6; i++) i};
final seedCatalogIds = {for (var i = 1; i <= 25; i++) i};

final _clientRefPattern = RegExp(r'^[A-Za-z0-9_-]{1,64}$');
final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
const _periods = {'WEEKLY', 'MONTHLY', 'QUARTERLY', 'YEARLY'};
const _statuses = {'TRIAL', 'ACTIVE', 'PAUSED', 'CANCELLED', 'EXPIRED'};

/// Pesan 400 `VALIDATION` yang akan dijawab server untuk [body] (POST bila
/// [forUpdate] `false`, PUT bila `true`), satu pesan per kolom. Kosong = server
/// menerima.
///
/// Urutannya sama dengan server: anotasi `@Valid` dulu (bila ada yang gagal,
/// server berhenti di situ), lalu `SubscriptionRules.periksa`, lalu
/// keberadaan kategori dan katalog.
Map<String, String> serverRuleViolations(
  Map<String, Object?> body, {
  bool forUpdate = false,
  Set<int>? categoryIds,
  Set<int>? catalogIds,
}) {
  final errors = <String, String>{};
  void add(String key, String message) =>
      errors.putIfAbsent(key, () => message);

  /// Mencatat tipe salah, lalu menganggap kolomnya kosong.
  Null rejectType(String key) {
    add(key, wrongType);
    return null;
  }

  // Nilai bertipe salah ditolak Jackson sebelum anotasi diperiksa.
  int? intOf(String key) => switch (body[key]) {
    null => null,
    final int value => value,
    _ => rejectType(key),
  };
  String? textOf(String key) => switch (body[key]) {
    null => null,
    final String value => value,
    _ => rejectType(key),
  };
  String? enumOf(String key, Set<String> allowed) => switch (textOf(key)) {
    null => null,
    final String value when allowed.contains(value) => value,
    _ => rejectType(key),
  };
  DateTime? dateOf(String key) {
    final value = textOf(key);
    if (value == null) return null;
    final date = _parseDate(value);
    if (date == null) add(key, wrongType);
    return date;
  }

  // ---- @Valid: anotasi kolom ----
  if (!forUpdate) {
    final clientRef = textOf('clientRef');
    if (clientRef != null && !_clientRefPattern.hasMatch(clientRef)) {
      add('clientRef', clientRefFormat);
    }
  }

  final rawName = textOf('name');
  // Server men-trim dengan String.trim() Java: membuang karakter ≤ U+0020.
  final name = rawName == null ? null : _javaTrim(rawName);
  if (name == null || name.isEmpty) {
    add('name', nameRequired);
  } else if (name.length > 100) {
    add('name', nameTooLong);
  }

  final price = intOf('priceIdr');
  if (price == null) {
    add('priceIdr', priceRequired);
  } else if (price < 1 || price > 100000000) {
    add('priceIdr', priceRange);
  }

  final period = enumOf('billingPeriod', _periods);
  if (period == null) add('billingPeriod', periodRequired);

  final billingDay = intOf('billingDay');
  if (billingDay == null) {
    add('billingDay', billingDayRequired);
  } else if (billingDay < 1 || billingDay > 31) {
    add('billingDay', billingDayRange);
  }

  final billingMonth = intOf('billingMonth');
  if (billingMonth != null && (billingMonth < 1 || billingMonth > 12)) {
    add('billingMonth', billingMonthRange);
  }

  if (dateOf('nextPaymentDate') == null) {
    add('nextPaymentDate', nextPaymentRequired);
  }

  final status = enumOf('status', _statuses);
  if (status == null) add('status', statusRequired);

  if (dateOf('statusChangedAt') == null) {
    add('statusChangedAt', statusChangedAtRequired);
  }

  final categoryId = intOf('categoryId');
  final catalogId = intOf('catalogServiceId');
  final reminder = intOf('reminderDaysBefore');
  final trialStart = dateOf('trialStartDate');
  final trialEnd = dateOf('trialEndDate');

  final priceAfterTrial = intOf('priceAfterTrialIdr');
  if (priceAfterTrial != null &&
      (priceAfterTrial < 1 || priceAfterTrial > 100000000)) {
    add('priceAfterTrialIdr', priceAfterTrialRange);
  }

  if (body['isConverted'] case final value? when value is! bool) {
    add('isConverted', wrongType);
  }

  if (forUpdate) {
    final version = intOf('version');
    if (version == null) {
      add('version', versionRequired);
    } else if (version < 0) {
      add('version', versionRange);
    }
  }

  if (errors.isNotEmpty) return errors;

  // ---- SubscriptionRules.periksa ----
  // BR-03: bulan tagihan hanya untuk YEARLY, dan wajib untuk YEARLY.
  final yearly = period == 'YEARLY';
  if (yearly && billingMonth == null) {
    add('billingMonth', billingMonthRequiredYearly);
  } else if (!yearly && billingMonth != null) {
    add('billingMonth', billingMonthOnlyYearly);
  }

  // BR-04: null = mati; pengingat 7 hari tidak boleh untuk WEEKLY.
  if (reminder != null && !const {1, 3, 7}.contains(reminder)) {
    add('reminderDaysBefore', reminderChoices);
  } else if (reminder == 7 && period == 'WEEKLY') {
    add('reminderDaysBefore', reminderWeekly);
  }

  // BR-06: TRIAL wajib ketiga kolom trial, dan biaya = harga setelah trial.
  if (status == 'TRIAL') {
    if (trialStart == null) add('trialStartDate', trialStartRequired);
    if (trialEnd == null) add('trialEndDate', trialEndRequired);
    if (priceAfterTrial == null) {
      add('priceAfterTrialIdr', trialPriceRequired);
    } else if (priceAfterTrial != price) {
      add('priceIdr', trialPriceSame);
    }
  }

  // US-12 AC5: berlaku untuk semua status; tanggal sama diterima.
  if (trialStart != null && trialEnd != null && trialEnd.isBefore(trialStart)) {
    add('trialEndDate', trialRange);
  }

  // ---- SubscriptionService.validasi: kategori dan katalog ----
  if (categoryId != null &&
      !(categoryIds ?? seedCategoryIds).contains(categoryId)) {
    add('categoryId', categoryMissing);
  }
  if (catalogId != null &&
      !(catalogIds ?? seedCatalogIds).contains(catalogId)) {
    add('catalogServiceId', catalogMissing);
  }
  return errors;
}

/// `String.trim()` Java: membuang karakter ≤ U+0020 di kedua ujung (berbeda
/// dengan `trim()` Dart; R4 no. 7).
String _javaTrim(String value) {
  var start = 0;
  var end = value.length;
  while (start < end && value.codeUnitAt(start) <= 0x20) {
    start++;
  }
  while (end > start && value.codeUnitAt(end - 1) <= 0x20) {
    end--;
  }
  return value.substring(start, end);
}

/// `LocalDate.parse` yang ketat: `YYYY-MM-DD` dan tanggalnya ada.
DateTime? _parseDate(String value) {
  if (!_datePattern.hasMatch(value)) return null;
  final year = int.parse(value.substring(0, 4));
  final month = int.parse(value.substring(5, 7));
  final day = int.parse(value.substring(8, 10));
  final date = DateTime.utc(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    return null;
  }
  return date;
}
