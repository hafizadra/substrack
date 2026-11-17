import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/services/subscription_maintenance_service.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

import '../../fakes/fake_subscription_repository.dart';

void main() {
  late FakeSubscriptionRepository repo;
  late SubscriptionMaintenanceService service;

  setUp(() {
    repo = FakeSubscriptionRepository();
    service = SubscriptionMaintenanceService(repo);
  });

  tearDown(() => repo.close());

  /// Menjalankan rutinitas untuk [today] dengan isi database [subscriptions].
  Future<({int updated, int skipped})> run(
    DateTime today,
    List<Subscription> subscriptions,
  ) {
    // `run` sudah mendengarkan watchAll sebelum data dikirim.
    final result = service.run(today: today);
    repo.emit(subscriptions);
    return result;
  }

  Subscription trial({int id = 1, required DateTime endDate}) =>
      testSubscription(
        id: id,
        name: 'Netflix',
        priceIdr: 65000,
        nextPaymentDate: endDate,
        status: SubscriptionStatus.trial,
        trialStartDate: DateTime.utc(2026, 11, 1),
        trialEndDate: endDate,
        priceAfterTrialIdr: 65000,
      );

  group('konversi trial (BR-06)', () {
    test('trial yang sudah berakhir disimpan sebagai ACTIVE', () async {
      final result = await run(DateTime.utc(2026, 11, 18), [
        trial(endDate: DateTime.utc(2026, 11, 17)),
      ]);

      expect(result, (updated: 1, skipped: 0));
      final saved = repo.updated.single;
      expect(saved.status, SubscriptionStatus.active);
      expect(saved.priceIdr, 65000);
      expect(saved.isConverted, isTrue);
      expect(saved.statusChangedAt, DateTime.utc(2026, 11, 18));
      // trialEndDate 17 Nov lalu roll-forward bulanan (BR-03).
      expect(saved.nextPaymentDate, DateTime.utc(2026, 12, 17));
    });

    test('trial yang berakhir hari ini belum dikonversi', () async {
      final result = await run(DateTime.utc(2026, 11, 17), [
        trial(endDate: DateTime.utc(2026, 11, 17)),
      ]);

      expect(result, (updated: 0, skipped: 0));
      expect(repo.updated, isEmpty);
    });
  });

  group('roll-forward (BR-03)', () {
    test('ACTIVE yang tanggal tagihannya lewat dimajukan', () async {
      // BR-03 (TC-21): billingDay 31, 31 Jan → 28 Feb → 31 Mar.
      final result = await run(DateTime.utc(2027, 3, 1), [
        testSubscription(nextPaymentDate: DateTime.utc(2027, 1, 31)),
      ]);

      expect(result, (updated: 1, skipped: 0));
      expect(repo.updated.single.nextPaymentDate, DateTime.utc(2027, 3, 31));
    });

    test('hanya langganan yang berubah yang disimpan ulang', () async {
      final today = DateTime.utc(2026, 11, 17);
      final past = DateTime.utc(2026, 11, 10);
      final result = await run(today, [
        testSubscription(id: 1, nextPaymentDate: past),
        // Tagihan tepat hari ini tidak dimajukan.
        testSubscription(id: 2, nextPaymentDate: today),
        testSubscription(id: 3, nextPaymentDate: DateTime.utc(2026, 12, 1)),
        // BR-02: status tidak aktif tidak ditagih, jadi tidak dimajukan.
        for (final (i, status) in [
          SubscriptionStatus.paused,
          SubscriptionStatus.cancelled,
          SubscriptionStatus.expired,
        ].indexed)
          testSubscription(id: 4 + i, nextPaymentDate: past, status: status),
      ]);

      expect(result, (updated: 1, skipped: 0));
      expect(repo.updated.map((s) => s.id), [1]);
    });
  });

  group('data rusak', () {
    test('dilewati tanpa menghentikan langganan lain', () async {
      final ended = DateTime.utc(2026, 11, 10);
      final result = await run(DateTime.utc(2026, 11, 17), [
        trial(id: 1, endDate: ended),
        // TRIAL tanpa trialEndDate (BR-06) dan billingDay di luar 1–31
        // (BR-03) melempar ArgumentError di logika domain.
        trial(id: 2, endDate: ended).copyWith(trialEndDate: () => null),
        testSubscription(id: 3, nextPaymentDate: ended).copyWith(billingDay: 0),
        testSubscription(id: 4, nextPaymentDate: ended),
      ]);

      expect(result, (updated: 2, skipped: 2));
      expect(repo.updated.map((s) => s.id), [1, 4]);
    });
  });
}
