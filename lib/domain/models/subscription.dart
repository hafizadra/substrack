import '../date_only.dart';
import 'billing_period.dart';
import 'subscription_status.dart';

/// Satu langganan atau free trial milik pengguna.
///
/// Semua field tanggal tagihan/trial berbentuk tanggal tanpa jam
/// (`DateTime.utc(y, m, d)`, lihat [dateOnly]). `createdAt` dan `updatedAt`
/// adalah waktu biasa dan boleh punya jam.
class Subscription {
  Subscription({
    this.id,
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
    this.reminderDaysBefore = 3,
    this.trialStartDate,
    this.trialEndDate,
    this.priceAfterTrialIdr,
    this.isConverted = false,
    required this.createdAt,
    required this.updatedAt,
  }) : assert(isDateOnly(nextPaymentDate), 'nextPaymentDate harus dateOnly'),
       assert(isDateOnly(statusChangedAt), 'statusChangedAt harus dateOnly'),
       assert(
         trialStartDate == null || isDateOnly(trialStartDate),
         'trialStartDate harus dateOnly',
       ),
       assert(
         trialEndDate == null || isDateOnly(trialEndDate),
         'trialEndDate harus dateOnly',
       );

  /// ID lokal; `null` bila belum disimpan.
  final int? id;
  final String name;

  /// Harga per siklus dalam rupiah bulat (BR-08).
  final int priceIdr;
  final BillingPeriod billingPeriod;

  /// Tanggal 1–31 dari tanggal pembayaran (BR-03).
  final int billingDay;

  /// Bulan 1–12, hanya untuk [BillingPeriod.yearly] (BR-03).
  final int? billingMonth;
  final DateTime nextPaymentDate;
  final SubscriptionStatus status;

  /// Tanggal status terakhir berubah (BR-09).
  final DateTime statusChangedAt;

  /// `null` = Tanpa Kategori.
  final int? categoryId;
  final int? catalogServiceId;

  /// Jumlah hari sebelum tagihan; `null` = pengingat mati (BR-04).
  final int? reminderDaysBefore;
  final DateTime? trialStartDate;
  final DateTime? trialEndDate;
  final int? priceAfterTrialIdr;

  /// `true` bila langganan ini hasil konversi trial (BR-06).
  final bool isConverted;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Field nullable menerima fungsi supaya bisa dikosongkan:
  /// `copyWith(reminderDaysBefore: () => null)` mematikan pengingat,
  /// sedangkan tidak mengisi parameternya mempertahankan nilai lama.
  Subscription copyWith({
    int? Function()? id,
    String? name,
    int? priceIdr,
    BillingPeriod? billingPeriod,
    int? billingDay,
    int? Function()? billingMonth,
    DateTime? nextPaymentDate,
    SubscriptionStatus? status,
    DateTime? statusChangedAt,
    int? Function()? categoryId,
    int? Function()? catalogServiceId,
    int? Function()? reminderDaysBefore,
    DateTime? Function()? trialStartDate,
    DateTime? Function()? trialEndDate,
    int? Function()? priceAfterTrialIdr,
    bool? isConverted,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Subscription(
      id: id != null ? id() : this.id,
      name: name ?? this.name,
      priceIdr: priceIdr ?? this.priceIdr,
      billingPeriod: billingPeriod ?? this.billingPeriod,
      billingDay: billingDay ?? this.billingDay,
      billingMonth: billingMonth != null ? billingMonth() : this.billingMonth,
      nextPaymentDate: nextPaymentDate ?? this.nextPaymentDate,
      status: status ?? this.status,
      statusChangedAt: statusChangedAt ?? this.statusChangedAt,
      categoryId: categoryId != null ? categoryId() : this.categoryId,
      catalogServiceId: catalogServiceId != null
          ? catalogServiceId()
          : this.catalogServiceId,
      reminderDaysBefore: reminderDaysBefore != null
          ? reminderDaysBefore()
          : this.reminderDaysBefore,
      trialStartDate: trialStartDate != null
          ? trialStartDate()
          : this.trialStartDate,
      trialEndDate: trialEndDate != null ? trialEndDate() : this.trialEndDate,
      priceAfterTrialIdr: priceAfterTrialIdr != null
          ? priceAfterTrialIdr()
          : this.priceAfterTrialIdr,
      isConverted: isConverted ?? this.isConverted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Subscription &&
      other.id == id &&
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
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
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
    createdAt,
    updatedAt,
  );

  @override
  String toString() =>
      'Subscription(id: $id, name: $name, priceIdr: $priceIdr, '
      'billingPeriod: ${billingPeriod.name}, billingDay: $billingDay, '
      'billingMonth: $billingMonth, nextPaymentDate: $nextPaymentDate, '
      'status: ${status.name}, statusChangedAt: $statusChangedAt, '
      'categoryId: $categoryId, catalogServiceId: $catalogServiceId, '
      'reminderDaysBefore: $reminderDaysBefore, '
      'trialStartDate: $trialStartDate, trialEndDate: $trialEndDate, '
      'priceAfterTrialIdr: $priceAfterTrialIdr, isConverted: $isConverted, '
      'createdAt: $createdAt, updatedAt: $updatedAt)';
}
