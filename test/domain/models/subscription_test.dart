import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

Subscription _trial() => Subscription(
  id: 1,
  name: 'Spotify',
  priceIdr: 0,
  billingPeriod: BillingPeriod.monthly,
  billingDay: 31,
  nextPaymentDate: DateTime.utc(2027, 1, 31),
  status: SubscriptionStatus.trial,
  statusChangedAt: DateTime.utc(2027, 1, 1),
  categoryId: 2,
  catalogServiceId: 5,
  trialStartDate: DateTime.utc(2027, 1, 1),
  trialEndDate: DateTime.utc(2027, 1, 31),
  priceAfterTrialIdr: 54990,
  createdAt: DateTime(2027, 1, 1, 10, 15),
  updatedAt: DateTime(2027, 1, 1, 10, 15),
);

void main() {
  group('nilai bawaan', () {
    test('pengingat 3 hari dan belum dikonversi', () {
      final s = _trial();

      // BR-04: pengingat bawaan H-3.
      expect(s.reminderDaysBefore, 3);
      // BR-06: isConverted baru true setelah konversi trial.
      expect(s.isConverted, isFalse);
      expect(s.billingMonth, isNull);
    });
  });

  group('copyWith', () {
    test('tanpa argumen menghasilkan nilai yang sama', () {
      final s = _trial();

      expect(s.copyWith(), s);
    });

    test('hanya mengganti field yang diisi', () {
      final s = _trial();
      final result = s.copyWith(
        status: SubscriptionStatus.active,
        priceIdr: 54990,
        isConverted: true,
      );

      expect(result.status, SubscriptionStatus.active);
      expect(result.priceIdr, 54990);
      expect(result.isConverted, isTrue);
      expect(result.name, 'Spotify');
      expect(result.trialEndDate, DateTime.utc(2027, 1, 31));
      expect(result.categoryId, 2);
    });

    test('field nullable bisa dikosongkan dengan () => null', () {
      final result = _trial().copyWith(
        reminderDaysBefore: () => null, // BR-04: pengingat mati
        categoryId: () => null, // US-02 AC5: Tanpa Kategori
        catalogServiceId: () => null,
        trialStartDate: () => null,
        trialEndDate: () => null,
        priceAfterTrialIdr: () => null,
        id: () => null,
      );

      expect(result.reminderDaysBefore, isNull);
      expect(result.categoryId, isNull);
      expect(result.catalogServiceId, isNull);
      expect(result.trialStartDate, isNull);
      expect(result.trialEndDate, isNull);
      expect(result.priceAfterTrialIdr, isNull);
      expect(result.id, isNull);
    });

    test('field nullable bisa diisi nilai baru', () {
      final result = _trial().copyWith(
        billingPeriod: BillingPeriod.yearly,
        billingMonth: () => 2,
        reminderDaysBefore: () => 7,
      );

      expect(result.billingPeriod, BillingPeriod.yearly);
      expect(result.billingMonth, 2);
      expect(result.reminderDaysBefore, 7);
    });

    test('tidak mengubah objek asal (immutable)', () {
      final s = _trial();
      s.copyWith(name: 'Netflix', reminderDaysBefore: () => null);

      expect(s.name, 'Spotify');
      expect(s.reminderDaysBefore, 3);
    });
  });

  group('kesamaan', () {
    test('dua langganan dengan isi sama dianggap sama', () {
      expect(_trial(), _trial());
      expect(_trial().hashCode, _trial().hashCode);
    });

    test('beda satu field dianggap berbeda', () {
      expect(_trial().copyWith(priceIdr: 1), isNot(_trial()));
      expect(_trial().copyWith(trialEndDate: () => null), isNot(_trial()));
    });
  });

  group('assert tanggal tanpa jam', () {
    test('menolak nextPaymentDate yang punya jam', () {
      expect(
        () => _trial().copyWith(nextPaymentDate: DateTime.utc(2027, 1, 31, 9)),
        throwsA(isA<AssertionError>()),
      );
    });

    test('menolak statusChangedAt lokal (bukan UTC)', () {
      expect(
        () => _trial().copyWith(statusChangedAt: DateTime(2027, 1, 1)),
        throwsA(isA<AssertionError>()),
      );
    });

    test('menolak trialStartDate dan trialEndDate yang punya jam', () {
      expect(
        () => _trial().copyWith(
          trialStartDate: () => DateTime.utc(2027, 1, 1, 0, 1),
        ),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => _trial().copyWith(trialEndDate: () => DateTime(2027, 1, 31)),
        throwsA(isA<AssertionError>()),
      );
    });

    test('createdAt dan updatedAt boleh punya jam', () {
      expect(
        () => _trial().copyWith(updatedAt: DateTime(2027, 2, 1, 14, 30)),
        returnsNormally,
      );
    });
  });
}
