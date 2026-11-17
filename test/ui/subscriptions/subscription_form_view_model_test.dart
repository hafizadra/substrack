import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';
import 'package:subscription_tracker/ui/subscriptions/view_models/subscription_form_view_model.dart';

import '../../fakes/fake_category_repository.dart';
import '../../fakes/fake_subscription_repository.dart';

void main() {
  final today = DateTime.utc(2026, 11, 17);

  late FakeSubscriptionRepository repo;
  late FakeCategoryRepository categories;
  late ProviderContainer container;

  setUp(() {
    repo = FakeSubscriptionRepository();
    categories = FakeCategoryRepository();
    container = ProviderContainer(
      overrides: [
        subscriptionRepositoryProvider.overrideWithValue(repo),
        categoryRepositoryProvider.overrideWithValue(categories),
        todayProvider.overrideWithValue(today),
      ],
      // Matikan retry otomatis Riverpod agar error tidak memicu timer.
      retry: (_, _) => null,
    );
    // Menjaga provider autoDispose tetap hidup selama test.
    container.listen(subscriptionFormViewModelProvider, (_, _) {});
  });

  tearDown(() async {
    container.dispose();
    await repo.close();
  });

  SubscriptionFormViewModel viewModel() =>
      container.read(subscriptionFormViewModelProvider.notifier);

  SubscriptionFormState form() =>
      container.read(subscriptionFormViewModelProvider).requireValue;

  Future<SubscriptionFormState> loaded() =>
      container.read(subscriptionFormViewModelProvider.future);

  group('build', () {
    test('memuat kategori dan nilai bawaan', () async {
      final state = await loaded();

      expect(state.categories, testCategories);
      expect(state.billingPeriod, BillingPeriod.monthly);
      expect(state.nextPaymentDate, isNull);
      // US-02 AC5: belum memilih = Tanpa Kategori.
      expect(state.categoryId, isNull);
      // BR-04: bawaan 3 hari.
      expect(state.reminderDaysBefore, 3);
      expect(state.isSaving, isFalse);
    });

    test('rentang tanggal: hari ini sampai 5 tahun ke depan', () async {
      final state = await loaded();

      expect(state.firstPaymentDate, today);
      expect(state.lastPaymentDate, DateTime.utc(2031, 11, 17));
    });

    test('error bila kategori gagal dimuat, lalu retry memuat ulang', () async {
      categories.getAllError = StateError('database rusak');
      container.invalidate(subscriptionFormViewModelProvider);
      await expectLater(loaded(), throwsStateError);

      categories.getAllError = null;
      viewModel().retry();

      expect((await loaded()).categories, testCategories);
    });
  });

  group('pengingat (BR-04)', () {
    test('mingguan hanya 1, 3, atau mati; siklus lain 1, 3, 7, mati', () async {
      await loaded();
      expect(form().reminderOptions, [1, 3, 7, null]);

      viewModel().setBillingPeriod(BillingPeriod.weekly);
      expect(form().reminderOptions, [1, 3, null]);

      viewModel().setBillingPeriod(BillingPeriod.yearly);
      expect(form().reminderOptions, [1, 3, 7, null]);
    });

    test('7 hari menjadi 3 saat siklus diganti ke mingguan', () async {
      await loaded();
      viewModel().setReminderDays(7);

      viewModel().setBillingPeriod(BillingPeriod.weekly);

      expect(form().billingPeriod, BillingPeriod.weekly);
      expect(form().reminderDaysBefore, 3);
    });

    test('pilihan yang masih valid tidak diubah saat siklus diganti', () async {
      await loaded();
      viewModel().setReminderDays(1);
      viewModel().setBillingPeriod(BillingPeriod.weekly);
      expect(form().reminderDaysBefore, 1);

      viewModel().setReminderDays(null);
      viewModel().setBillingPeriod(BillingPeriod.monthly);
      expect(form().reminderDaysBefore, isNull);
    });

    test('7 hari untuk mingguan ditolak', () async {
      await loaded();
      viewModel().setBillingPeriod(BillingPeriod.weekly);

      expect(() => viewModel().setReminderDays(7), throwsArgumentError);
      expect(form().reminderDaysBefore, 3);
    });
  });

  group('save', () {
    test('menyimpan ACTIVE dengan biaya, anchor, dan statusChangedAt '
        '(US-02 AC2, BR-03, BR-08)', () async {
      await loaded();
      viewModel()
        ..setNextPaymentDate(DateTime.utc(2027, 1, 31))
        ..setCategory(2)
        ..setReminderDays(7);

      final saved = await viewModel().save(
        name: '  Spotify  ',
        priceText: '54.990',
      );

      expect(saved, isTrue);
      final sub = repo.added.single;
      expect(sub.name, 'Spotify');
      expect(sub.priceIdr, 54990);
      expect(sub.billingPeriod, BillingPeriod.monthly);
      expect(sub.nextPaymentDate, DateTime.utc(2027, 1, 31));
      expect(sub.billingDay, 31);
      expect(sub.billingMonth, isNull);
      expect(sub.status, SubscriptionStatus.active);
      expect(sub.statusChangedAt, today);
      expect(sub.categoryId, 2);
      expect(sub.reminderDaysBefore, 7);
      expect(sub.trialEndDate, isNull);
      expect(form().isSaving, isFalse);
    });

    // BR-03: billingMonth hanya untuk tahunan.
    test('tahunan menyimpan billingMonth', () async {
      await loaded();
      viewModel()
        ..setBillingPeriod(BillingPeriod.yearly)
        ..setNextPaymentDate(DateTime.utc(2028, 2, 29));

      await viewModel().save(name: 'Canva', priceText: '1200000');

      final sub = repo.added.single;
      expect(sub.billingDay, 29);
      expect(sub.billingMonth, 2);
    });

    test('pengingat mati dan Tanpa Kategori disimpan sebagai null', () async {
      await loaded();
      viewModel()
        ..setNextPaymentDate(today)
        ..setReminderDays(null);

      await viewModel().save(name: 'Netflix', priceText: '54990');

      expect(repo.added.single.reminderDaysBefore, isNull);
      expect(repo.added.single.categoryId, isNull);
    });

    test('mengembalikan false bila repository gagal', () async {
      repo.addError = StateError('database rusak');
      await loaded();
      viewModel().setNextPaymentDate(today);

      final saved = await viewModel().save(name: 'Spotify', priceText: '54990');

      expect(saved, isFalse);
      expect(form().isSaving, isFalse);
    });

    // US-02 AC1 dan AC3 (BR-08): form yang belum valid tidak disimpan.
    test('input tidak valid ditolak dan tidak disimpan', () async {
      await loaded();

      await expectLater(
        viewModel().save(name: 'Spotify', priceText: '54990'),
        throwsArgumentError,
        reason: 'tanggal belum dipilih',
      );

      viewModel().setNextPaymentDate(today);
      for (final price in ['', '0', '-5', '12,5', '100000001', 'Rp54990']) {
        await expectLater(
          viewModel().save(name: 'Spotify', priceText: price),
          throwsArgumentError,
          reason: price,
        );
      }
      await expectLater(
        viewModel().save(name: '   ', priceText: '54990'),
        throwsArgumentError,
      );
      expect(repo.added, isEmpty);
    });
  });

  group('validateSubscriptionName', () {
    test('wajib diisi dan maksimal 100 karakter', () {
      expect(validateSubscriptionName(null), 'Nama wajib diisi');
      expect(validateSubscriptionName('  '), 'Nama wajib diisi');
      expect(validateSubscriptionName('Spotify'), isNull);
      expect(validateSubscriptionName('a' * 100), isNull);
      expect(validateSubscriptionName('a' * 101), 'Maksimal 100 karakter');
    });
  });
}
