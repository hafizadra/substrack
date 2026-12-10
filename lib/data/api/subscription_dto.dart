import 'package:drift/drift.dart' show Value;

import '../../domain/models/billing_period.dart';
import '../../domain/models/subscription_status.dart';
import '../database/app_database.dart';

/// Satu langganan dalam bentuk JSON `substrack-api` (tugas B.3.2,
/// architecture.md 7.4.1).
///
/// Kunci JSON sama dengan kolom Drift `subscriptions`; `id` server menjadi
/// [remoteId] di HP. Perbedaan yang dipetakan di sini:
/// - Enum: JSON huruf besar (`ACTIVE`), Drift `.name` huruf kecil (`active`)
///   (R4 no. 6).
/// - Kolom bernilai `null` **selalu dikirim** sebagai `null`, karena server
///   tidak mengisi bawaan: `reminderDaysBefore: null` = pengingat mati,
///   padahal Drift punya bawaan 3 (R4 no. 5).
///
/// Tanggal disimpan sebagai teks `YYYY-MM-DD`, sama dengan Drift, jadi tidak
/// pernah melewati `DateTime` dan zona waktu. `createdAt` dan `updatedAt`
/// server diabaikan: HP punya waktu sendiri.
///
/// Membaca JSON sengaja ketat ([SubscriptionDto.fromJson]): server menulis
/// harga sebagai `int` Java dan tanggal sebagai `LocalDate`, jadi jawaban
/// yang lain dari itu berarti kontraknya berubah atau body bukan dari server.
class SubscriptionDto {
  const SubscriptionDto({
    this.remoteId,
    required this.clientRef,
    required this.name,
    required this.priceIdr,
    required this.billingPeriod,
    required this.billingDay,
    this.billingMonth,
    required this.nextPaymentDate,
    required this.status,
    required this.statusChangedAt,
    this.categoryId,
    this.catalogServiceId,
    this.reminderDaysBefore,
    this.trialStartDate,
    this.trialEndDate,
    this.priceAfterTrialIdr,
    required this.isConverted,
    this.version,
  });

  /// Dari jawaban server (`GET`, `POST`, `PUT`). Melempar [FormatException]
  /// bila bentuknya tidak sesuai kontrak: kunci hilang (termasuk kunci yang
  /// nilainya boleh `null`), tipe salah (misalnya `"54990"` atau `54990.0`),
  /// enum yang tidak dikenal atau berhuruf kecil, atau tanggal yang tidak ada.
  /// Kunci lain (`createdAt`, `updatedAt`, kunci baru) diabaikan.
  factory SubscriptionDto.fromJson(Object? json) {
    if (json is! Map) {
      throw const FormatException('Langganan bukan objek JSON');
    }
    final r = _JsonReader(json);
    return SubscriptionDto(
      remoteId: r.integer('id'),
      clientRef: r.text('clientRef'),
      name: r.text('name'),
      priceIdr: r.integer('priceIdr'),
      billingPeriod: r.enumValue('billingPeriod', _billingPeriodFromJson),
      billingDay: r.integer('billingDay'),
      billingMonth: r.nullableInteger('billingMonth'),
      nextPaymentDate: r.date('nextPaymentDate'),
      status: r.enumValue('status', _statusFromJson),
      statusChangedAt: r.date('statusChangedAt'),
      categoryId: r.nullableInteger('categoryId'),
      catalogServiceId: r.nullableInteger('catalogServiceId'),
      reminderDaysBefore: r.nullableInteger('reminderDaysBefore'),
      trialStartDate: r.nullableDate('trialStartDate'),
      trialEndDate: r.nullableDate('trialEndDate'),
      priceAfterTrialIdr: r.nullableInteger('priceAfterTrialIdr'),
      isConverted: r.boolean('isConverted'),
      version: r.integer('version'),
    );
  }

  /// Dari baris Drift: [remoteId] dan [version] diambil dari `remoteId` dan
  /// `remoteVersion` (keduanya `null` bila belum pernah terkirim).
  factory SubscriptionDto.fromRow(SubscriptionRow row) => SubscriptionDto(
    remoteId: row.remoteId,
    clientRef: row.clientRef,
    name: row.name,
    priceIdr: row.priceIdr,
    billingPeriod: row.billingPeriod,
    billingDay: row.billingDay,
    billingMonth: row.billingMonth,
    nextPaymentDate: row.nextPaymentDate,
    status: row.status,
    statusChangedAt: row.statusChangedAt,
    categoryId: row.categoryId,
    catalogServiceId: row.catalogServiceId,
    reminderDaysBefore: row.reminderDaysBefore,
    trialStartDate: row.trialStartDate,
    trialEndDate: row.trialEndDate,
    priceAfterTrialIdr: row.priceAfterTrialIdr,
    isConverted: row.isConverted,
    version: row.remoteVersion,
  );

  /// Kunci kolom data yang dikirim di POST dan PUT, urut seperti tabel.
  static const dataKeys = [
    'name',
    'priceIdr',
    'billingPeriod',
    'billingDay',
    'billingMonth',
    'nextPaymentDate',
    'status',
    'statusChangedAt',
    'categoryId',
    'catalogServiceId',
    'reminderDaysBefore',
    'trialStartDate',
    'trialEndDate',
    'priceAfterTrialIdr',
    'isConverted',
  ];

  /// `id` di server; `null` = belum pernah terkirim.
  final int? remoteId;
  final String clientRef;
  final String name;
  final int priceIdr;
  final BillingPeriod billingPeriod;
  final int billingDay;
  final int? billingMonth;

  /// `YYYY-MM-DD`.
  final String nextPaymentDate;
  final SubscriptionStatus status;

  /// `YYYY-MM-DD`.
  final String statusChangedAt;
  final int? categoryId;
  final int? catalogServiceId;

  /// `null` = pengingat mati (BR-04).
  final int? reminderDaysBefore;

  /// `YYYY-MM-DD` atau `null`.
  final String? trialStartDate;

  /// `YYYY-MM-DD` atau `null`.
  final String? trialEndDate;
  final int? priceAfterTrialIdr;
  final bool isConverted;

  /// `version` server (*optimistic lock*); `null` = belum pernah terkirim.
  final int? version;

  /// Body `POST /subscriptions`: `clientRef` + semua kolom data, tanpa `id`
  /// dan `version` (milik server).
  Map<String, Object?> toCreateJson() => {
    'clientRef': clientRef,
    ..._dataJson(),
  };

  /// Body `PUT /subscriptions/{id}`: semua kolom data + [version]. Server
  /// mengabaikan `clientRef`, jadi tidak dikirim. Melempar [StateError] bila
  /// [version] belum ada (baris belum pernah terkirim, jadi belum bisa PUT).
  Map<String, Object?> toUpdateJson() {
    final version = this.version;
    if (version == null) {
      throw StateError('PUT butuh version; baris ini belum pernah terkirim');
    }
    return {..._dataJson(), 'version': version};
  }

  Map<String, Object?> _dataJson() => {
    'name': name,
    'priceIdr': priceIdr,
    'billingPeriod': _billingPeriodToJson(billingPeriod),
    'billingDay': billingDay,
    'billingMonth': billingMonth,
    'nextPaymentDate': nextPaymentDate,
    'status': _statusToJson(status),
    'statusChangedAt': statusChangedAt,
    'categoryId': categoryId,
    'catalogServiceId': catalogServiceId,
    'reminderDaysBefore': reminderDaysBefore,
    'trialStartDate': trialStartDate,
    'trialEndDate': trialEndDate,
    'priceAfterTrialIdr': priceAfterTrialIdr,
    'isConverted': isConverted,
  };

  /// Kolom Drift yang berasal dari server: semua kolom data, `clientRef`,
  /// `remoteId`, dan `remoteVersion`. `id`, `createdAt`, `updatedAt`,
  /// `syncState`, dan `syncError` sengaja tidak diisi; petugas sinkronisasi
  /// (B.3.3, B.3.4) yang menentukannya.
  SubscriptionsCompanion toCompanion() => SubscriptionsCompanion(
    remoteId: Value(remoteId),
    clientRef: Value(clientRef),
    remoteVersion: Value(version),
    name: Value(name),
    priceIdr: Value(priceIdr),
    billingPeriod: Value(billingPeriod),
    billingDay: Value(billingDay),
    billingMonth: Value(billingMonth),
    nextPaymentDate: Value(nextPaymentDate),
    status: Value(status),
    statusChangedAt: Value(statusChangedAt),
    categoryId: Value(categoryId),
    catalogServiceId: Value(catalogServiceId),
    reminderDaysBefore: Value(reminderDaysBefore),
    trialStartDate: Value(trialStartDate),
    trialEndDate: Value(trialEndDate),
    priceAfterTrialIdr: Value(priceAfterTrialIdr),
    isConverted: Value(isConverted),
  );

  @override
  bool operator ==(Object other) =>
      other is SubscriptionDto &&
      other.remoteId == remoteId &&
      other.clientRef == clientRef &&
      other.name == name &&
      other.priceIdr == priceIdr &&
      other.billingPeriod == billingPeriod &&
      other.billingDay == billingDay &&
      other.billingMonth == billingMonth &&
      other.nextPaymentDate == nextPaymentDate &&
      other.status == status &&
      other.statusChangedAt == statusChangedAt &&
      other.categoryId == categoryId &&
      other.catalogServiceId == catalogServiceId &&
      other.reminderDaysBefore == reminderDaysBefore &&
      other.trialStartDate == trialStartDate &&
      other.trialEndDate == trialEndDate &&
      other.priceAfterTrialIdr == priceAfterTrialIdr &&
      other.isConverted == isConverted &&
      other.version == version;

  @override
  int get hashCode => Object.hash(
    remoteId,
    clientRef,
    name,
    priceIdr,
    billingPeriod,
    billingDay,
    billingMonth,
    nextPaymentDate,
    status,
    statusChangedAt,
    categoryId,
    catalogServiceId,
    reminderDaysBefore,
    trialStartDate,
    trialEndDate,
    priceAfterTrialIdr,
    isConverted,
    version,
  );

  @override
  String toString() =>
      'SubscriptionDto(remoteId: $remoteId, clientRef: $clientRef, '
      'version: $version, ${_dataJson()})';
}

// Pemetaan enum ditulis lengkap, bukan `.name.toUpperCase()`: bila kelak ada
// nilai enum baru, `switch` ini tidak bisa di-compile sampai nilainya
// dipetakan, jadi tidak ada nilai yang terkirim dengan ejaan tebakan.

String _billingPeriodToJson(BillingPeriod period) => switch (period) {
  BillingPeriod.weekly => 'WEEKLY',
  BillingPeriod.monthly => 'MONTHLY',
  BillingPeriod.quarterly => 'QUARTERLY',
  BillingPeriod.yearly => 'YEARLY',
};

BillingPeriod? _billingPeriodFromJson(String value) => switch (value) {
  'WEEKLY' => BillingPeriod.weekly,
  'MONTHLY' => BillingPeriod.monthly,
  'QUARTERLY' => BillingPeriod.quarterly,
  'YEARLY' => BillingPeriod.yearly,
  _ => null,
};

String _statusToJson(SubscriptionStatus status) => switch (status) {
  SubscriptionStatus.trial => 'TRIAL',
  SubscriptionStatus.active => 'ACTIVE',
  SubscriptionStatus.paused => 'PAUSED',
  SubscriptionStatus.cancelled => 'CANCELLED',
  SubscriptionStatus.expired => 'EXPIRED',
};

SubscriptionStatus? _statusFromJson(String value) => switch (value) {
  'TRIAL' => SubscriptionStatus.trial,
  'ACTIVE' => SubscriptionStatus.active,
  'PAUSED' => SubscriptionStatus.paused,
  'CANCELLED' => SubscriptionStatus.cancelled,
  'EXPIRED' => SubscriptionStatus.expired,
  _ => null,
};

/// Pembaca kolom JSON yang ketat. Setiap kegagalan melempar
/// [FormatException] berisi nama kuncinya saja, bukan nilainya.
class _JsonReader {
  _JsonReader(this._json);

  final Map<dynamic, dynamic> _json;

  static final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// Nilai [key]; kunci yang tidak ada berbeda dengan kunci bernilai `null`.
  Object? _value(String key) {
    if (!_json.containsKey(key)) {
      throw FormatException('Kunci "$key" tidak ada');
    }
    return _json[key];
  }

  Never _wrongType(String key, String expected) =>
      throw FormatException('Kunci "$key" harus $expected');

  // `jsonDecode` membaca `54990` sebagai int dan `54990.0` sebagai double,
  // jadi pola `int()` menolak angka pecahan.
  int integer(String key) => switch (_value(key)) {
    final int value => value,
    _ => _wrongType(key, 'bilangan bulat'),
  };

  int? nullableInteger(String key) => switch (_value(key)) {
    null => null,
    final int value => value,
    _ => _wrongType(key, 'bilangan bulat atau null'),
  };

  String text(String key) => switch (_value(key)) {
    final String value => value,
    _ => _wrongType(key, 'teks'),
  };

  bool boolean(String key) => switch (_value(key)) {
    final bool value => value,
    _ => _wrongType(key, 'true/false'),
  };

  T enumValue<T>(String key, T? Function(String) parse) {
    final value = parse(text(key));
    if (value == null) _wrongType(key, 'nilai enum yang dikenal');
    return value;
  }

  String date(String key) {
    final value = text(key);
    if (!_isCalendarDate(value)) _wrongType(key, 'tanggal YYYY-MM-DD');
    return value;
  }

  String? nullableDate(String key) {
    if (_value(key) == null) return null;
    return date(key);
  }

  /// `YYYY-MM-DD` yang benar-benar ada (`2026-02-30` ditolak).
  static bool _isCalendarDate(String value) {
    if (!_datePattern.hasMatch(value)) return false;
    final year = int.parse(value.substring(0, 4));
    final month = int.parse(value.substring(5, 7));
    final day = int.parse(value.substring(8, 10));
    final date = DateTime.utc(year, month, day);
    return date.year == year && date.month == month && date.day == day;
  }
}
