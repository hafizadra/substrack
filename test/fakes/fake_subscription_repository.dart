import 'dart:async';

import 'package:subscription_tracker/data/repositories/subscription_repository.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

/// Repository palsu untuk test ViewModel dan widget.
///
/// `watchAll` tidak mengirim apa-apa sampai test memanggil [emit] atau
/// [emitError], sehingga state loading, data, dan error bisa diatur sendiri.
/// Kirim data setelah ada yang mendengarkan (stream broadcast tidak
/// menyimpan kiriman lama).
class FakeSubscriptionRepository implements SubscriptionRepository {
  final _controller = StreamController<List<Subscription>>.broadcast();

  /// Berapa kali `watchAll` dipanggil (naik saat ViewModel dibangun ulang).
  int watchAllCount = 0;

  /// Langganan yang disimpan lewat [add], sudah diberi `id`.
  final added = <Subscription>[];

  /// Bila diisi, [add] melempar error ini (simulasi database gagal).
  Object? addError;

  /// Data untuk [getById]; tidak ikut dikirim lewat `watchAll`.
  final stored = <Subscription>[];

  /// Langganan yang disimpan lewat [update], sesuai urutan panggilan.
  final updated = <Subscription>[];

  /// Bila diisi, [update] melempar error ini.
  Object? updateError;

  /// Id yang dihapus lewat [delete], sesuai urutan panggilan.
  final deletedIds = <int>[];

  /// Bila diisi, [delete] melempar error ini.
  Object? deleteError;

  void emit(List<Subscription> subscriptions) => _controller.add(subscriptions);

  void emitError(Object error) => _controller.addError(error);

  Future<void> close() => _controller.close();

  @override
  Stream<List<Subscription>> watchAll() {
    watchAllCount++;
    return _controller.stream;
  }

  @override
  Future<Subscription?> getById(int id) async =>
      stored.where((s) => s.id == id).firstOrNull;

  @override
  Future<Subscription> add(Subscription subscription) async {
    if (addError case final error?) throw error;
    final saved = subscription.copyWith(id: () => added.length + 1);
    added.add(saved);
    return saved;
  }

  /// Hanya mencatat; test mengirim daftar baru lewat [emit] bila perlu.
  @override
  Future<Subscription> update(Subscription subscription) async {
    if (updateError case final error?) throw error;
    updated.add(subscription);
    return subscription;
  }

  /// Hanya mencatat id; test mengirim daftar baru lewat [emit] bila perlu.
  @override
  Future<void> delete(int id) async {
    if (deleteError case final error?) throw error;
    deletedIds.add(id);
  }
}

/// Langganan contoh untuk test; isi hanya field yang relevan.
Subscription testSubscription({
  int id = 1,
  String name = 'Spotify',
  int priceIdr = 54990,
  BillingPeriod billingPeriod = BillingPeriod.monthly,
  DateTime? nextPaymentDate,
  SubscriptionStatus status = SubscriptionStatus.active,
  DateTime? trialStartDate,
  DateTime? trialEndDate,
  int? priceAfterTrialIdr,
  bool isConverted = false,
}) {
  final next = nextPaymentDate ?? DateTime.utc(2026, 11, 20);
  return Subscription(
    id: id,
    name: name,
    priceIdr: priceIdr,
    billingPeriod: billingPeriod,
    billingDay: next.day,
    billingMonth: billingPeriod == BillingPeriod.yearly ? next.month : null,
    nextPaymentDate: next,
    status: status,
    statusChangedAt: DateTime.utc(2026, 11, 1),
    trialStartDate: trialStartDate,
    trialEndDate: trialEndDate,
    priceAfterTrialIdr: priceAfterTrialIdr,
    isConverted: isConverted,
    createdAt: DateTime(2026, 11, 1),
    updatedAt: DateTime(2026, 11, 1),
  );
}
