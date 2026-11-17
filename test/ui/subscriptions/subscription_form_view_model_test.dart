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
  // Hari ini bawaan; beberapa test menggesernya lewat useToday.
  late DateTime today;

  late FakeSubscriptionRepository repo;
  late FakeCategoryRepository categories;
  late ProviderContainer container;

  ProviderContainer createContainer() {
    final container = ProviderContainer(
      overrides: [
        subscriptionRepositoryProvider.overrideWithValue(repo),
        categoryRepositoryProvider.overrideWithValue(categories),
        todayProvider.overrideWithValue(today),
      ],
      // Matikan retry otomatis Riverpod agar error tidak memicu timer.
      retry: (_, _) => null,
    );
    // Menjaga provider autoDispose tetap hidup selama test (mode tambah).
    container.listen(subscriptionFormViewModelProvider(null), (_, _) {});
    return container;
  }

  setUp(() {
    today = DateTime.utc(2026, 11, 17);
    repo = FakeSubscriptionRepository();
    categories = FakeCategoryRepository();
    container = createContainer();
  });

  /// Mengganti hari ini; dipanggil sebelum form dimuat. Dipakai supaya
  /// tanggal contoh BR-03 (31 Jan, 29 Feb) tetap masuk rentang BR-13.
  void useToday(DateTime date) {
    container.dispose();
    today = date;
    container = createContainer();
  }

  tearDown(() async {
    container.dispose();
    await repo.close();
  });

  // Parameter `id`: `null` = mode tambah, angka = mode ubah.
  SubscriptionFormViewModel viewModel([int? id]) =>
      container.read(subscriptionFormViewModelProvider(id).notifier);

  SubscriptionFormState form([int? id]) {
    final form = container
        .read(subscriptionFormViewModelProvider(id))
        .requireValue;
    if (form == null) fail('form tidak ditemukan');
    return form;
  }

  Future<SubscriptionFormState?> loadedOrNull([int? id]) {
    container.listen(subscriptionFormViewModelProvider(id), (_, _) {});
    return container.read(subscriptionFormViewModelProvider(id).future);
  }

  Future<SubscriptionFormState> loaded([int? id]) async {
    final form = await loadedOrNull(id);
    if (form == null) fail('form tidak ditemukan');
    return form;
  }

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

    // BR-13: bawaan bulanan → hari ini sampai hari ini + 1 bulan.
    test('rentang tanggal: hari ini sampai hari ini + 1 bulan', () async {
      final state = await loaded();

      expect(state.firstPaymentDate, today);
      expect(state.lastPaymentDate, DateTime.utc(2026, 12, 17));
    });

    test('error bila kategori gagal dimuat, lalu retry memuat ulang', () async {
      categories.getAllError = StateError('database rusak');
      container.invalidate(subscriptionFormViewModelProvider(null));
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

  group('rentang tanggal tagihan (BR-13)', () {
    test('batas akhir mengikuti siklus', () async {
      await loaded();

      viewModel().setBillingPeriod(BillingPeriod.weekly);
      expect(form().lastPaymentDate, DateTime.utc(2026, 11, 24));
      viewModel().setBillingPeriod(BillingPeriod.quarterly);
      expect(form().lastPaymentDate, DateTime.utc(2027, 2, 17));
      viewModel().setBillingPeriod(BillingPeriod.yearly);
      expect(form().lastPaymentDate, DateTime.utc(2027, 11, 17));
      expect(form().firstPaymentDate, today);
    });

    test('tanggal di luar rentang ditolak; kedua ujung boleh', () async {
      await loaded();

      expect(
        () => viewModel().setNextPaymentDate(DateTime.utc(2026, 12, 18)),
        throwsArgumentError,
      );
      expect(
        () => viewModel().setNextPaymentDate(DateTime.utc(2026, 11, 16)),
        throwsArgumentError,
      );
      expect(form().nextPaymentDate, isNull);

      viewModel().setNextPaymentDate(DateTime.utc(2026, 12, 17));
      expect(form().nextPaymentDate, DateTime.utc(2026, 12, 17));
      viewModel().setNextPaymentDate(today);
      expect(form().nextPaymentDate, today);
    });

    test('siklus diganti: tanggal di luar rentang dikosongkan dan diminta '
        'pilih ulang', () async {
      await loaded();
      viewModel().setNextPaymentDate(DateTime.utc(2026, 11, 30));

      viewModel().setBillingPeriod(BillingPeriod.weekly);

      expect(form().nextPaymentDate, isNull);
      expect(form().paymentDateNeedsRepick, isTrue);

      viewModel().setNextPaymentDate(DateTime.utc(2026, 11, 20));
      expect(form().nextPaymentDate, DateTime.utc(2026, 11, 20));
      expect(form().paymentDateNeedsRepick, isFalse);
    });

    test('siklus diganti: tanggal yang masih di rentang tetap', () async {
      await loaded();
      viewModel().setNextPaymentDate(DateTime.utc(2026, 11, 24));

      viewModel().setBillingPeriod(BillingPeriod.weekly);
      viewModel().setBillingPeriod(BillingPeriod.yearly);

      expect(form().nextPaymentDate, DateTime.utc(2026, 11, 24));
      expect(form().paymentDateNeedsRepick, isFalse);
    });

    // Keputusan 3.3c (A): tanggal lama di luar rentang tetap boleh sampai
    // siklusnya diganti.
    test('mode ubah: tanggal lama yang lebih jauh tetap boleh selama siklus '
        'sama', () async {
      repo.stored.add(
        testSubscription(id: 9, nextPaymentDate: DateTime.utc(2027, 3, 1)),
      );
      final state = await loaded(9);

      expect(state.nextPaymentDate, DateTime.utc(2027, 3, 1));
      expect(state.lastPaymentDate, DateTime.utc(2027, 3, 1));
      expect(state.paymentDateNeedsRepick, isFalse);
      await viewModel(9).save(name: 'Spotify', priceText: '54990');
      expect(repo.updated.single.nextPaymentDate, DateTime.utc(2027, 3, 1));

      viewModel(9).setBillingPeriod(BillingPeriod.weekly);
      expect(form(9).nextPaymentDate, isNull);
      expect(form(9).paymentDateNeedsRepick, isTrue);
      expect(form(9).lastPaymentDate, DateTime.utc(2026, 11, 24));
    });

    test('mode ubah: tanggal lama yang lewat tetap jadi batas awal', () async {
      repo.stored.add(
        testSubscription(id: 10, nextPaymentDate: DateTime.utc(2026, 11, 2)),
      );
      await loaded(10);

      viewModel(10).setBillingPeriod(BillingPeriod.weekly);

      expect(form(10).nextPaymentDate, DateTime.utc(2026, 11, 2));
      expect(form(10).firstPaymentDate, DateTime.utc(2026, 11, 2));
      expect(form(10).lastPaymentDate, DateTime.utc(2026, 11, 24));
    });
  });

  group('save', () {
    test('menyimpan ACTIVE dengan biaya, anchor, dan statusChangedAt '
        '(US-02 AC2, BR-03, BR-08)', () async {
      // 31 Jan 2027 masuk rentang bulanan (BR-13) bila hari ini 15 Jan 2027.
      useToday(DateTime.utc(2027, 1, 15));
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
      // 29 Feb 2028 masuk rentang tahunan (BR-13) bila hari ini 1 Mar 2027.
      useToday(DateTime.utc(2027, 3, 1));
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

  group('mode ubah (US-05 AC1)', () {
    // Langganan yang dulu trial (sudah dikonversi), supaya terlihat bahwa
    // field trial tidak ikut berubah.
    final original = testSubscription(
      id: 5,
      nextPaymentDate: DateTime.utc(2026, 12, 20),
      trialStartDate: DateTime.utc(2026, 10, 1),
      trialEndDate: DateTime.utc(2026, 10, 20),
      priceAfterTrialIdr: 54990,
      isConverted: true,
    ).copyWith(categoryId: () => 2, reminderDaysBefore: () => 7);

    setUp(() => repo.stored.add(original));

    test('memuat data lama ke form', () async {
      final state = await loaded(5);

      expect(state.isEditing, isTrue);
      expect(state.original, original);
      expect(state.categories, testCategories);
      expect(state.initialName, 'Spotify');
      // Sudah bertitik karena formatter hanya jalan saat mengetik.
      expect(state.initialPriceText, '54.990');
      expect(state.billingPeriod, BillingPeriod.monthly);
      expect(state.nextPaymentDate, DateTime.utc(2026, 12, 20));
      expect(state.categoryId, 2);
      expect(state.reminderDaysBefore, 7);
      expect(state.isTrialLocked, isFalse);
    });

    test('mode tambah: isian awal kosong', () async {
      final state = await loaded();

      expect(state.isEditing, isFalse);
      expect(state.initialName, '');
      expect(state.initialPriceText, '');
    });

    test('id yang tidak ada: null (tidak ditemukan)', () async {
      expect(await loadedOrNull(99), isNull);
    });

    test('batas awal date picker = tanggal lama atau hari ini, mana yang '
        'lebih dulu', () async {
      // Tanggal lama sudah lewat (roll-forward baru ada di 6.3).
      repo.stored.add(
        testSubscription(id: 6, nextPaymentDate: DateTime.utc(2026, 11, 2)),
      );

      expect((await loaded(6)).firstPaymentDate, DateTime.utc(2026, 11, 2));
      expect((await loaded(5)).firstPaymentDate, today);
      // Tanggal lama id 5 (20 Des 2026) lebih jauh dari hari ini + 1 bulan.
      expect((await loaded(5)).lastPaymentDate, DateTime.utc(2026, 12, 20));
    });

    test('simpan memakai update; status, trial, dan waktu tidak berubah '
        '(BR-08, BR-09)', () async {
      await loaded(5);
      viewModel(5)
        ..setCategory(null)
        ..setReminderDays(1);

      final saved = await viewModel(5)
          .save(name: '  Spotify Family  ', priceText: '86.990');

      expect(saved, isTrue);
      expect(repo.added, isEmpty);
      expect(
        repo.updated.single,
        original.copyWith(
          name: 'Spotify Family',
          priceIdr: 86990,
          categoryId: () => null,
          reminderDaysBefore: () => 1,
        ),
      );
      final sub = repo.updated.single;
      expect(sub.id, 5);
      expect(sub.status, SubscriptionStatus.active);
      expect(sub.statusChangedAt, original.statusChangedAt);
      expect(sub.createdAt, original.createdAt);
      expect(sub.trialEndDate, original.trialEndDate);
      expect(sub.priceAfterTrialIdr, 54990);
      expect(sub.isConverted, isTrue);
      expect(form(5).isSaving, isFalse);
    });

    // BR-03: billingDay 31 yang sedang jatuh 28 Feb tidak boleh jadi 28.
    test('anchor tetap bila tanggal dan siklus tidak diganti', () async {
      repo.stored.add(
        testSubscription(
          id: 7,
          nextPaymentDate: DateTime.utc(2027, 2, 28),
        ).copyWith(billingDay: 31),
      );
      await loaded(7);

      await viewModel(7).save(name: 'Spotify', priceText: '60.000');

      expect(repo.updated.single.billingDay, 31);
      expect(repo.updated.single.nextPaymentDate, DateTime.utc(2027, 2, 28));
    });

    // BR-03: tanggal atau siklus baru menjadi anchor baru.
    test('anchor dihitung ulang bila tanggal atau siklus diganti', () async {
      repo.stored.add(
        testSubscription(
          id: 7,
          nextPaymentDate: DateTime.utc(2027, 2, 28),
        ).copyWith(billingDay: 31),
      );
      await loaded(7);

      // BR-13: tanggal baru harus di rentang hari ini + 1 bulan.
      viewModel(7).setNextPaymentDate(DateTime.utc(2026, 12, 15));
      await viewModel(7).save(name: 'Spotify', priceText: '54990');
      expect(repo.updated.last.billingDay, 15);
      expect(repo.updated.last.billingMonth, isNull);

      viewModel(7)
        ..setNextPaymentDate(DateTime.utc(2027, 2, 28))
        ..setBillingPeriod(BillingPeriod.yearly);
      await viewModel(7).save(name: 'Spotify', priceText: '54990');
      expect(repo.updated.last.billingPeriod, BillingPeriod.yearly);
      expect(repo.updated.last.billingDay, 28);
      expect(repo.updated.last.billingMonth, 2);
    });

    test('mengembalikan false bila update gagal', () async {
      repo.updateError = StateError('database rusak');
      await loaded(5);

      final saved = await viewModel(5).save(name: 'Spotify', priceText: '1');

      expect(saved, isFalse);
      expect(form(5).isSaving, isFalse);
    });

    // BR-06: TRIAL belum bisa diubah sampai tugas 5.1.
    test('TRIAL terkunci dan tidak bisa disimpan', () async {
      repo.stored.add(
        testSubscription(
          id: 8,
          status: SubscriptionStatus.trial,
          trialStartDate: DateTime.utc(2026, 11, 10),
          trialEndDate: DateTime.utc(2026, 11, 24),
          priceAfterTrialIdr: 54990,
        ),
      );

      expect((await loaded(8)).isTrialLocked, isTrue);
      await expectLater(
        viewModel(8).save(name: 'Spotify', priceText: '1'),
        throwsStateError,
      );
      expect(repo.updated, isEmpty);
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
