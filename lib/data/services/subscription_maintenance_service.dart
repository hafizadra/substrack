import 'dart:developer';

import '../../domain/logic/billing_date_calculator.dart';
import '../../domain/logic/trial_resolver.dart';
import '../../domain/models/subscription.dart';
import '../repositories/subscription_repository.dart';

/// Rutinitas "saat aplikasi dibuka" (architecture.md bagian 6): konversi
/// trial yang sudah berakhir (BR-06), lalu roll-forward tanggal tagihan
/// ACTIVE yang sudah lewat (BR-03). Tugas 6.3 menambahkan penjadwalan ulang
/// pengingat ke rutinitas yang sama.
class SubscriptionMaintenanceService {
  SubscriptionMaintenanceService(this._repository);

  final SubscriptionRepository _repository;

  /// Memproses semua langganan untuk [today] (tanggal tanpa jam).
  ///
  /// Hanya langganan yang berubah yang disimpan ulang (`updated`). Langganan
  /// dengan data rusak ([ArgumentError] dari logika domain) dilewati dan
  /// dicatat (`skipped`), supaya langganan lain tetap diproses.
  Future<({int updated, int skipped})> run({required DateTime today}) async {
    final subscriptions = await _repository.watchAll().first;
    var updated = 0;
    var skipped = 0;
    for (final original in subscriptions) {
      final Subscription refreshed;
      try {
        refreshed = BillingDateCalculator.rollForward(
          TrialResolver.convertIfEnded(original, today: today),
          today: today,
        );
      } on ArgumentError catch (error) {
        log(
          'Langganan id ${original.id} dilewati: data tidak valid',
          name: 'SubscriptionMaintenance',
          error: error,
        );
        skipped++;
        continue;
      }
      if (refreshed == original) continue;
      await _repository.update(refreshed);
      updated++;
    }
    return (updated: updated, skipped: skipped);
  }
}
