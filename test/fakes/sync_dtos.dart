import 'package:subscription_tracker/data/api/subscription_dto.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

/// Pembantu test pull (tugas B.3.4): DTO seperti jawaban server.

/// Satu baris server bulanan dengan isi bawaan yang mudah dibedakan.
SubscriptionDto serverDto({
  required int id,
  required String clientRef,
  String name = 'Netflix',
  int price = 54990,
  int version = 0,
  String nextPaymentDate = '2030-01-15',
  int billingDay = 15,
  SubscriptionStatus status = SubscriptionStatus.active,
  int? categoryId,
  int? catalogServiceId,
  int? reminderDaysBefore = 3,
  String? trialStartDate,
  String? trialEndDate,
  int? priceAfterTrialIdr,
}) => SubscriptionDto(
  remoteId: id,
  clientRef: clientRef,
  name: name,
  priceIdr: price,
  billingPeriod: BillingPeriod.monthly,
  billingDay: billingDay,
  nextPaymentDate: nextPaymentDate,
  status: status,
  statusChangedAt: '2026-12-01',
  categoryId: categoryId,
  catalogServiceId: catalogServiceId,
  reminderDaysBefore: reminderDaysBefore,
  trialStartDate: trialStartDate,
  trialEndDate: trialEndDate,
  priceAfterTrialIdr: priceAfterTrialIdr,
  isConverted: false,
  version: version,
);

/// [dto] dengan `remoteId`, `version`, dan bila diberi, nama/harga lain.
SubscriptionDto withRemote(
  SubscriptionDto dto, {
  required int remoteId,
  required int version,
  String? name,
  int? price,
}) => SubscriptionDto(
  remoteId: remoteId,
  clientRef: dto.clientRef,
  name: name ?? dto.name,
  priceIdr: price ?? dto.priceIdr,
  billingPeriod: dto.billingPeriod,
  billingDay: dto.billingDay,
  billingMonth: dto.billingMonth,
  nextPaymentDate: dto.nextPaymentDate,
  status: dto.status,
  statusChangedAt: dto.statusChangedAt,
  categoryId: dto.categoryId,
  catalogServiceId: dto.catalogServiceId,
  reminderDaysBefore: dto.reminderDaysBefore,
  trialStartDate: dto.trialStartDate,
  trialEndDate: dto.trialEndDate,
  priceAfterTrialIdr: dto.priceAfterTrialIdr,
  isConverted: dto.isConverted,
  version: version,
);

/// Kolom data [dto] dalam bentuk JSON, untuk
/// `FakeSubscriptionServer.addOnServer`.
Map<String, Object?> dataJson(SubscriptionDto dto) {
  final json = dto.toCreateJson()..remove('clientRef');
  return json;
}
