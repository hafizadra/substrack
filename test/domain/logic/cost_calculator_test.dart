import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/logic/cost_calculator.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

Subscription _sub(
  int priceIdr,
  BillingPeriod period, {
  SubscriptionStatus status = SubscriptionStatus.active,
}) => Subscription(
  name: 'Layanan',
  priceIdr: priceIdr,
  billingPeriod: period,
  billingDay: 1,
  billingMonth: period == BillingPeriod.yearly ? 1 : null,
  nextPaymentDate: DateTime.utc(2027, 1, 1),
  status: status,
  statusChangedAt: DateTime.utc(2026, 12, 1),
  createdAt: DateTime(2026, 12, 1),
  updatedAt: DateTime(2026, 12, 1),
);

void main() {
  group('annualCost', () {
    test('mengalikan harga sesuai siklus', () {
      // BR-01: weekly ×52, monthly ×12, quarterly ×4, yearly ×1.
      expect(CostCalculator.annualCost(BillingPeriod.weekly, 10000), 520000);
      expect(CostCalculator.annualCost(BillingPeriod.monthly, 54990), 659880);
      expect(
        CostCalculator.annualCost(BillingPeriod.quarterly, 150000),
        600000,
      );
      expect(CostCalculator.annualCost(BillingPeriod.yearly, 1200000), 1200000);
    });

    test('nominal maksimum tidak overflow', () {
      // BR-01 dengan batas BR-08 (Rp100.000.000).
      expect(
        CostCalculator.annualCost(BillingPeriod.weekly, 100000000),
        5200000000,
      );
    });
  });

  group('isCounted', () {
    test('hanya ACTIVE yang dihitung', () {
      // BR-02.
      for (final status in SubscriptionStatus.values) {
        expect(
          CostCalculator.isCounted(status),
          status == SubscriptionStatus.active,
          reason: status.name,
        );
      }
    });
  });

  group('totals', () {
    test('TC-08: Rp100.000 bulanan + Rp1.200.000 tahunan', () {
      // BR-01, contoh TC-08.
      final result = CostCalculator.totals([
        _sub(100000, BillingPeriod.monthly),
        _sub(1200000, BillingPeriod.yearly),
      ]);

      expect(result.annualIdr, 2400000);
      expect(result.monthlyIdr, 200000);
    });

    test('Rp10.000 mingguan: tahunan Rp520.000, bulanan Rp43.333', () {
      // BR-01: 520.000 ÷ 12 = 43.333,33 → dibulatkan ke bawah.
      final result = CostCalculator.totals([_sub(10000, BillingPeriod.weekly)]);

      expect(result.annualIdr, 520000);
      expect(result.monthlyIdr, 43333);
    });

    test('pembulatan 0,5 ke atas', () {
      // BR-01: 6 ÷ 12 = 0,5 → 1; 5 ÷ 12 = 0,42 → 0; 18 ÷ 12 = 1,5 → 2.
      expect(
        CostCalculator.totals([_sub(6, BillingPeriod.yearly)]).monthlyIdr,
        1,
      );
      expect(
        CostCalculator.totals([_sub(5, BillingPeriod.yearly)]).monthlyIdr,
        0,
      );
      expect(
        CostCalculator.totals([_sub(18, BillingPeriod.yearly)]).monthlyIdr,
        2,
      );
    });

    test('bulanan × 12 boleh berbeda dari tahunan kurang dari Rp12', () {
      // BR-01: selisih ini disengaja.
      final result = CostCalculator.totals([_sub(10000, BillingPeriod.weekly)]);
      final diff = (result.monthlyIdr * 12 - result.annualIdr).abs();

      expect(diff, greaterThan(0));
      expect(diff, lessThan(12));
    });

    test('tanpa pembulatan antar langganan', () {
      // BR-01: 2 × Rp10.000 mingguan = Rp1.040.000 ÷ 12 = 86.666,67 → 86.667,
      // bukan 2 × 43.333 = 86.666.
      final result = CostCalculator.totals([
        _sub(10000, BillingPeriod.weekly),
        _sub(10000, BillingPeriod.weekly),
      ]);

      expect(result.annualIdr, 1040000);
      expect(result.monthlyIdr, 86667);
    });

    test('empat siklus sekaligus (patokan AT-05)', () {
      // US-07 AC1, BR-01. Data AT-04 di docs/acceptance_test_mvp.md:
      // Rp10.000 mingguan × 52    =   Rp520.000
      // Rp54.990 bulanan × 12     =   Rp659.880
      // Rp150.000 triwulanan × 4  =   Rp600.000
      // Rp1.200.000 tahunan × 1   = Rp1.200.000
      // Total tahunan Rp2.979.880; bulanan 2.979.880 ÷ 12 = 248.323,33
      // → Rp248.323.
      final result = CostCalculator.totals([
        _sub(10000, BillingPeriod.weekly),
        _sub(54990, BillingPeriod.monthly),
        _sub(150000, BillingPeriod.quarterly),
        _sub(1200000, BillingPeriod.yearly),
      ]);

      expect(result.annualIdr, 2979880);
      expect(result.monthlyIdr, 248323);
    });

    test('hanya langganan ACTIVE yang dijumlahkan', () {
      // BR-02: TRIAL, PAUSED, CANCELLED, EXPIRED tidak dihitung.
      final result = CostCalculator.totals([
        _sub(100000, BillingPeriod.monthly),
        _sub(54990, BillingPeriod.monthly, status: SubscriptionStatus.trial),
        _sub(50000, BillingPeriod.monthly, status: SubscriptionStatus.paused),
        _sub(
          75000,
          BillingPeriod.monthly,
          status: SubscriptionStatus.cancelled,
        ),
        _sub(20000, BillingPeriod.weekly, status: SubscriptionStatus.expired),
      ]);

      expect(result.annualIdr, 1200000);
      expect(result.monthlyIdr, 100000);
    });

    test('daftar kosong menghasilkan Rp0', () {
      // BR-01, US-07 AC4.
      final result = CostCalculator.totals(const []);

      expect(result.annualIdr, 0);
      expect(result.monthlyIdr, 0);
    });

    test('tanpa langganan ACTIVE menghasilkan Rp0', () {
      // BR-02, US-07 AC4.
      final result = CostCalculator.totals([
        _sub(54990, BillingPeriod.monthly, status: SubscriptionStatus.trial),
        _sub(50000, BillingPeriod.yearly, status: SubscriptionStatus.paused),
      ]);

      expect(result.annualIdr, 0);
      expect(result.monthlyIdr, 0);
    });
  });
}
