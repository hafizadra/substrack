import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/dashboard/view_models/dashboard_view_model.dart';

import '../../fakes/fake_subscription_repository.dart';

void main() {
  group('DashboardSummary.from', () {
    // BR-01, TC-08: Rp100.000 bulanan + Rp1.200.000 tahunan.
    test('TC-08: total bulanan Rp200.000, tahunan Rp2.400.000', () {
      final summary = DashboardSummary.from([
        testSubscription(id: 1, priceIdr: 100000),
        testSubscription(
          id: 2,
          priceIdr: 1200000,
          billingPeriod: BillingPeriod.yearly,
        ),
      ]);

      expect(summary.monthlyIdr, 200000);
      expect(summary.annualIdr, 2400000);
      expect(summary.monthlyLabel, 'Rp200.000');
      expect(summary.annualLabel, 'Rp2.400.000');
      expect(summary.hasSubscriptions, isTrue);
    });

    // BR-02: hanya ACTIVE yang dihitung.
    test('TRIAL, PAUSED, CANCELLED, EXPIRED tidak masuk total', () {
      final summary = DashboardSummary.from([
        testSubscription(id: 1, priceIdr: 100000),
        for (final (i, status) in [
          SubscriptionStatus.trial,
          SubscriptionStatus.paused,
          SubscriptionStatus.cancelled,
          SubscriptionStatus.expired,
        ].indexed)
          testSubscription(id: i + 2, priceIdr: 50000, status: status),
      ]);

      expect(summary.monthlyIdr, 100000);
      expect(summary.annualIdr, 1200000);
    });

    // US-07 AC4.
    test('tanpa ACTIVE: Rp0, tetapi tetap tercatat punya langganan', () {
      final summary = DashboardSummary.from([
        testSubscription(status: SubscriptionStatus.paused),
      ]);

      expect(summary.monthlyLabel, 'Rp0');
      expect(summary.annualLabel, 'Rp0');
      expect(summary.hasSubscriptions, isTrue);
    });

    // US-07 AC4.
    test('daftar kosong: Rp0 dan hasSubscriptions false', () {
      final summary = DashboardSummary.from([]);

      expect(summary.monthlyLabel, 'Rp0');
      expect(summary.annualLabel, 'Rp0');
      expect(summary.hasSubscriptions, isFalse);
    });
  });

  group('DashboardViewModel', () {
    late FakeSubscriptionRepository repo;
    late ProviderContainer container;

    setUp(() {
      repo = FakeSubscriptionRepository();
      container = ProviderContainer(
        overrides: [subscriptionRepositoryProvider.overrideWithValue(repo)],
        // Matikan retry otomatis Riverpod agar error tidak memicu timer.
        retry: (_, _) => null,
      );
      container.listen(dashboardViewModelProvider, (_, _) {});
    });

    tearDown(() async {
      container.dispose();
      await repo.close();
    });

    test('loading sampai repository mengirim data pertama', () {
      expect(
        container.read(dashboardViewModelProvider),
        isA<AsyncLoading<DashboardSummary>>(),
      );
    });

    // US-07 AC3: total ikut berubah saat langganan ditambah, diubah, dihapus.
    test('total berubah setiap kali watchAll mengirim daftar baru', () async {
      repo.emit([testSubscription(id: 1, priceIdr: 100000)]);
      var summary = await container.read(dashboardViewModelProvider.future);
      expect(summary.monthlyIdr, 100000);

      // Ditambah.
      repo.emit([
        testSubscription(id: 1, priceIdr: 100000),
        testSubscription(
          id: 2,
          priceIdr: 1200000,
          billingPeriod: BillingPeriod.yearly,
        ),
      ]);
      await Future<void>.delayed(Duration.zero);
      summary = container.read(dashboardViewModelProvider).requireValue;
      expect(summary.monthlyIdr, 200000);

      // Diubah: langganan 1 dibatalkan.
      repo.emit([
        testSubscription(
          id: 1,
          priceIdr: 100000,
          status: SubscriptionStatus.cancelled,
        ),
        testSubscription(
          id: 2,
          priceIdr: 1200000,
          billingPeriod: BillingPeriod.yearly,
        ),
      ]);
      await Future<void>.delayed(Duration.zero);
      summary = container.read(dashboardViewModelProvider).requireValue;
      expect(summary.monthlyIdr, 100000);

      // Dihapus semua.
      repo.emit([]);
      await Future<void>.delayed(Duration.zero);
      summary = container.read(dashboardViewModelProvider).requireValue;
      expect(summary.monthlyIdr, 0);
      expect(summary.hasSubscriptions, isFalse);
    });

    test(
      'error dari repository menjadi AsyncError, retry membaca ulang',
      () async {
        repo.emitError(StateError('database rusak'));
        await Future<void>.delayed(Duration.zero);
        expect(container.read(dashboardViewModelProvider).hasError, isTrue);

        container.read(dashboardViewModelProvider.notifier).retry();
        container.read(dashboardViewModelProvider);
        expect(repo.watchAllCount, 2);
      },
    );
  });
}
