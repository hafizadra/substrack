import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/services/notification_permission_service.dart';
import 'package:subscription_tracker/data/services/settings_service.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';
import 'package:subscription_tracker/ui/subscriptions/view_models/subscription_form_view_model.dart';

import '../../fakes/fake_category_repository.dart';
import '../../fakes/fake_notification_permission_service.dart';
import '../../fakes/fake_settings_service.dart';
import '../../fakes/fake_subscription_repository.dart';
import '../../helpers/test_providers.dart';

void main() {
  // Hari ini bawaan; beberapa test menggesernya lewat useToday.
  late DateTime today;

  late FakeSubscriptionRepository repo;
  late FakeCategoryRepository categories;
  late FakeNotificationPermissionService permission;
  late ProviderContainer container;

  // Isi shared_preferences palsu; diganti lewat useDefaultReminder.
  var prefs = <String, Object>{};

  // Bila diisi, menggantikan SettingsService asli (pembacaan tertunda).
  FakeSettingsService? settings;

  ProviderContainer createContainer() {
    final container = createTestContainer(
      permission: permission,
      sharedPreferences: prefs,
      overrides: [
        if (settings case final settings?)
          settingsServiceProvider.overrideWithValue(settings),
        subscriptionRepositoryProvider.overrideWithValue(repo),
        categoryRepositoryProvider.overrideWithValue(categories),
        // Membaca variabel `today`, supaya test bisa mengganti hari lalu
        // meng-invalidate provider seperti saat aplikasi di-resume.
        todayProvider.overrideWith((ref) => today),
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
    permission = FakeNotificationPermissionService();
    prefs = {};
    settings = null;
    container = createContainer();
  });

  /// Mengganti hari ini; dipanggil sebelum form dimuat. Dipakai supaya
  /// tanggal contoh BR-03 (31 Jan, 29 Feb) tetap masuk rentang BR-13.
  void useToday(DateTime date) {
    container.dispose();
    today = date;
    container = createContainer();
  }

  /// Mengisi pengingat bawaan di Pengaturan sebelum form dimuat; `null` =
  /// mati (disimpan sebagai 0, lihat SettingsService).
  void useDefaultReminder(int? days) {
    container.dispose();
    prefs = {
      SettingsService.defaultReminderDaysKey:
          days ?? SettingsService.reminderOffValue,
    };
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

  // Tugas 5.3: resume di hari berbeda meng-invalidate todayProvider.
  test('isian tidak hilang saat todayProvider berganti', () async {
    await loaded();
    viewModel().setBillingPeriod(BillingPeriod.yearly);
    viewModel().setReminderDays(7);

    today = DateTime.utc(2026, 11, 18);
    container.invalidate(todayProvider);
    await container.pump();
    // Bila form dibangun ulang, state loading masih membawa nilai lama;
    // tunggu sampai selesai supaya isian yang dibandingkan adalah hasil akhir.
    await loaded();

    expect(form().billingPeriod, BillingPeriod.yearly);
    expect(form().reminderDaysBefore, 7);
    // Hari ini form tetap tanggal saat form dibuka.
    expect(form().today, DateTime.utc(2026, 11, 17));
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

  group('pengingat bawaan dari Pengaturan (tugas 6.4b)', () {
    // BR-04: nilai bawaan mengisi pilihan pengingat di mode tambah.
    test('mengisi pengingat di mode tambah', () async {
      useDefaultReminder(1);
      expect((await loaded()).reminderDaysBefore, 1);

      useDefaultReminder(null);
      expect((await loaded()).reminderDaysBefore, isNull);
    });

    test('disimpan bersama langganan baru', () async {
      useDefaultReminder(7);
      await loaded();
      viewModel().setNextPaymentDate(today);

      await viewModel().save(name: 'Spotify', priceText: '54990');

      expect(repo.added.single.reminderDaysBefore, 7);
    });

    // BR-04: bawaan 7 tidak sah untuk mingguan; disesuaikan tanpa error,
    // lalu kembali ke bawaan karena pengguna belum memilih sendiri.
    test('bawaan 7: mingguan → 3, kembali ke bulanan → 7', () async {
      useDefaultReminder(7);
      await loaded();

      viewModel().setBillingPeriod(BillingPeriod.weekly);
      expect(form().reminderDaysBefore, 3);
      expect(form().reminderOptions, [1, 3, null]);

      viewModel().setBillingPeriod(BillingPeriod.monthly);
      expect(form().reminderDaysBefore, 7);
    });

    // BR-04: setelah pengguna memilih, siklus hanya menurunkan nilai yang
    // tidak sah; nilai bawaan tidak dipakai lagi.
    test('pilihan pengguna tidak diganti nilai bawaan', () async {
      useDefaultReminder(1);
      await loaded();
      viewModel().setReminderDays(7);

      viewModel().setBillingPeriod(BillingPeriod.weekly);
      expect(form().reminderDaysBefore, 3);

      viewModel().setBillingPeriod(BillingPeriod.monthly);
      expect(form().reminderDaysBefore, 3);
    });

    test('bawaan mati tetap mati di semua siklus', () async {
      useDefaultReminder(null);
      await loaded();

      for (final period in BillingPeriod.values) {
        viewModel().setBillingPeriod(period);
        expect(form().reminderDaysBefore, isNull, reason: period.name);
      }
    });

    // Mode ubah memakai nilai langganan itu sendiri, bukan nilai bawaan.
    test('mode ubah tidak terpengaruh', () async {
      useDefaultReminder(7);
      repo.stored.add(
        testSubscription(
          id: 5,
          nextPaymentDate: DateTime.utc(2026, 12, 20),
        ).copyWith(reminderDaysBefore: () => 1),
      );

      expect((await loaded(5)).reminderDaysBefore, 1);
      viewModel(5).setBillingPeriod(BillingPeriod.weekly);
      viewModel(5).setBillingPeriod(BillingPeriod.monthly);
      expect(form(5).reminderDaysBefore, 1);
    });

    // BR-06: trial baru menyimpan nilai bawaan untuk setelah konversi,
    // disesuaikan ke siklus setelah trial (BR-04).
    test('trial menyimpan bawaan yang disesuaikan ke siklusnya', () async {
      useDefaultReminder(7);
      await loaded();
      viewModel()
        ..setTrial(true)
        ..setBillingPeriod(BillingPeriod.weekly)
        ..setTrialEndDate(DateTime.utc(2026, 12, 10));

      await viewModel().save(name: 'Netflix', priceText: '54990');

      expect(repo.added.single.reminderDaysBefore, 3);
    });

    group('nilai bawaan dibaca asinkron', () {
      late Completer<void> gate;

      setUp(() {
        container.dispose();
        gate = Completer<void>();
        settings = FakeSettingsService(days: 7)..readGate = gate;
        container = createContainer();
      });

      test(
        'form tetap loading dan tidak bisa diisi sampai bawaan siap',
        () async {
          await container.pump();
          expect(
            container.read(subscriptionFormViewModelProvider(null)).isLoading,
            isTrue,
          );
          // Belum ada state, jadi pilihan pengguna belum mungkin dibuat.
          expect(
            () => viewModel().setReminderDays(1),
            throwsA(isA<AsyncValueIsLoadingException>()),
          );

          gate.complete();
          expect((await loaded()).reminderDaysBefore, 7);
        },
      );

      test('bawaan yang berubah setelah form terbuka tidak menimpa pilihan '
          'pengguna', () async {
        gate.complete();
        await loaded();
        viewModel().setReminderDays(1);

        // Pengaturan diganti saat form masih terbuka.
        await container.read(settingsServiceProvider).setDefaultReminderDays(3);
        await container.pump();

        expect(form().reminderDaysBefore, 1);
        viewModel().setBillingPeriod(BillingPeriod.yearly);
        expect(form().reminderDaysBefore, 1);
      });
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

  group('penanda langganan pertama (tugas 7.5b)', () {
    late FakeSettingsService fakeSettings;

    setUp(() {
      container.dispose();
      fakeSettings = FakeSettingsService();
      settings = fakeSettings;
      container = createContainer();
    });

    test('simpan baru yang berhasil mengisi penanda', () async {
      await loaded();
      viewModel().setNextPaymentDate(today);

      expect(
        await viewModel().save(name: 'Spotify', priceText: '54990'),
        isTrue,
      );
      expect(fakeSettings.hasSaved, isTrue);
    });

    test('simpan yang gagal tidak mengisi penanda', () async {
      repo.addError = StateError('database rusak');
      await loaded();
      viewModel().setNextPaymentDate(today);

      expect(
        await viewModel().save(name: 'Spotify', priceText: '54990'),
        isFalse,
      );
      expect(fakeSettings.hasSaved, isFalse);
    });

    test('penanda gagal ditulis → simpan tetap berhasil', () async {
      fakeSettings.markSavedError = StateError('prefs penuh');
      await loaded();
      viewModel().setNextPaymentDate(today);

      final saved = await viewModel().save(name: 'Spotify', priceText: '54990');

      expect(saved, isTrue);
      expect(repo.added, hasLength(1));
      expect(form().isSaving, isFalse);
      expect(fakeSettings.hasSaved, isFalse);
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
      expect(state.isTrial, isFalse);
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

    // US-06, tugas 5.2c: langganan tidak aktif hanya bisa dilihat dan
    // dihapus; pengaman untuk form yang dibuka lewat alamat langsung.
    test('ACTIVE dan TRIAL tidak terkunci', () async {
      repo.stored.add(
        testSubscription(
          id: 6,
          status: SubscriptionStatus.trial,
          trialStartDate: DateTime.utc(2026, 11, 10),
          trialEndDate: DateTime.utc(2026, 11, 24),
          priceAfterTrialIdr: 54990,
        ),
      );

      expect((await loaded(5)).isInactiveLocked, isFalse);
      expect((await loaded(6)).isInactiveLocked, isFalse);
      expect((await loaded()).isInactiveLocked, isFalse);
    });

    test(
      'tidak aktif: terkunci dan save melempar StateError tanpa update',
      () async {
        final inactive = {
          6: SubscriptionStatus.paused,
          7: SubscriptionStatus.cancelled,
          8: SubscriptionStatus.expired,
        };
        for (final MapEntry(key: id, value: status) in inactive.entries) {
          repo.stored.add(testSubscription(id: id, status: status));

          expect(
            (await loaded(id)).isInactiveLocked,
            isTrue,
            reason: status.name,
          );
          await expectLater(
            viewModel(id).save(name: 'Spotify', priceText: '54.990'),
            throwsA(
              isA<StateError>().having(
                (e) => e.message,
                'message',
                'Langganan tidak aktif tidak bisa diubah',
              ),
            ),
            reason: status.name,
          );
        }
        expect(repo.updated, isEmpty);
      },
    );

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
  });

  group('free trial (US-12, BR-06)', () {
    test('mode tambah: toggle mati, mulai trial bawaan hari ini', () async {
      final state = await loaded();

      expect(state.isTrial, isFalse);
      expect(state.trialStartDate, today);
      expect(state.trialEndDate, isNull);
    });

    // BR-06: mulai hari ini − 1 tahun s.d. hari ini; berakhir hari ini s.d.
    // hari ini + 1 tahun.
    test('rentang tanggal mulai dan berakhir trial', () async {
      final state = await loaded();

      expect(state.firstTrialStartDate, DateTime.utc(2025, 11, 17));
      expect(state.lastTrialStartDate, today);
      expect(state.firstTrialEndDate, today);
      expect(state.lastTrialEndDate, DateTime.utc(2027, 11, 17));
    });

    // BR-06 dengan pemotongan akhir bulan seperti BR-03.
    test('rentang dari 29 Feb dipotong ke 28 Feb', () async {
      useToday(DateTime.utc(2028, 2, 29));
      final state = await loaded();

      expect(state.firstTrialStartDate, DateTime.utc(2027, 2, 28));
      expect(state.lastTrialEndDate, DateTime.utc(2029, 2, 28));
    });

    test('tanggal di luar rentang ditolak; kedua ujung boleh', () async {
      await loaded();

      viewModel()
        ..setTrialStartDate(DateTime.utc(2025, 11, 17))
        ..setTrialStartDate(today)
        ..setTrialEndDate(today)
        ..setTrialEndDate(DateTime.utc(2027, 11, 17));
      expect(form().trialStartDate, today);
      expect(form().trialEndDate, DateTime.utc(2027, 11, 17));

      expect(
        () => viewModel().setTrialStartDate(DateTime.utc(2025, 11, 16)),
        throwsArgumentError,
      );
      expect(
        () => viewModel().setTrialStartDate(DateTime.utc(2026, 11, 18)),
        throwsArgumentError,
      );
      expect(
        () => viewModel().setTrialEndDate(DateTime.utc(2026, 11, 16)),
        throwsArgumentError,
      );
      expect(
        () => viewModel().setTrialEndDate(DateTime.utc(2027, 11, 18)),
        throwsArgumentError,
      );
    });

    // US-12 AC1, BR-06: status TRIAL, priceIdr = harga setelah trial
    // (keputusan 2.2), nextPaymentDate dan anchor dari trialEndDate.
    test('menyimpan TRIAL dengan harga setelah trial dan anchor dari '
        'tanggal berakhir', () async {
      await loaded();
      viewModel()
        ..setTrial(true)
        ..setTrialStartDate(DateTime.utc(2026, 11, 10))
        ..setTrialEndDate(DateTime.utc(2026, 12, 10))
        ..setCategory(2);

      final saved = await viewModel().save(
        name: '  Netflix  ',
        priceText: '54.990',
      );

      expect(saved, isTrue);
      final sub = repo.added.single;
      expect(sub.name, 'Netflix');
      expect(sub.status, SubscriptionStatus.trial);
      expect(sub.statusChangedAt, today);
      expect(sub.priceAfterTrialIdr, 54990);
      expect(sub.priceIdr, 54990);
      expect(sub.trialStartDate, DateTime.utc(2026, 11, 10));
      expect(sub.trialEndDate, DateTime.utc(2026, 12, 10));
      expect(sub.nextPaymentDate, DateTime.utc(2026, 12, 10));
      expect(sub.billingDay, 10);
      expect(sub.billingMonth, isNull);
      expect(sub.categoryId, 2);
      expect(sub.isConverted, isFalse);
      // BR-06: pengingat trial tidak memakai ini; disimpan untuk setelah
      // konversi (bawaan 3, BR-04).
      expect(sub.reminderDaysBefore, 3);
    });

    // BR-03: anchor tahunan dari trialEndDate.
    test(
      'TRIAL tahunan menyimpan billingMonth dari tanggal berakhir',
      () async {
        await loaded();
        viewModel()
          ..setTrial(true)
          ..setBillingPeriod(BillingPeriod.yearly)
          ..setTrialEndDate(DateTime.utc(2027, 1, 31));

        await viewModel().save(name: 'Duolingo', priceText: '300000');

        expect(repo.added.single.billingDay, 31);
        expect(repo.added.single.billingMonth, 1);
      },
    );

    test('mode trial tidak butuh tanggal tagihan berikutnya', () async {
      await loaded();
      viewModel()
        ..setTrial(true)
        ..setTrialEndDate(DateTime.utc(2026, 11, 24));

      expect(form().nextPaymentDate, isNull);
      expect(await viewModel().save(name: 'Netflix', priceText: '1'), isTrue);
    });

    test('tanggal berakhir belum dipilih ditolak', () async {
      await loaded();
      viewModel().setTrial(true);

      await expectLater(
        viewModel().save(name: 'Netflix', priceText: '54990'),
        throwsArgumentError,
      );
      expect(repo.added, isEmpty);
    });

    // US-12 AC5: tanggal berakhir lebih awal dari tanggal mulai ditolak.
    // Di mode tambah date picker mencegahnya; kasus ini muncul di mode ubah
    // yang rentangnya diperlebar oleh tanggal lama.
    test('tanggal berakhir sebelum tanggal mulai ditolak', () async {
      repo.stored.add(
        testSubscription(
          id: 9,
          status: SubscriptionStatus.trial,
          trialStartDate: DateTime.utc(2026, 11, 1),
          trialEndDate: DateTime.utc(2026, 11, 5),
          priceAfterTrialIdr: 54990,
        ),
      );
      await loaded(9);
      viewModel(9).setTrialStartDate(DateTime.utc(2026, 11, 10));

      expect(form(9).isTrialPeriodValid, isFalse);
      await expectLater(
        viewModel(9).save(name: 'Netflix', priceText: '54990'),
        throwsArgumentError,
      );
      expect(repo.updated, isEmpty);

      viewModel(9).setTrialEndDate(DateTime.utc(2026, 11, 20));
      expect(form(9).isTrialPeriodValid, isTrue);
    });

    test(
      'toggle mati lagi: disimpan sebagai ACTIVE tanpa field trial',
      () async {
        await loaded();
        viewModel()
          ..setTrial(true)
          ..setTrialEndDate(DateTime.utc(2026, 11, 24))
          ..setTrial(false)
          ..setNextPaymentDate(DateTime.utc(2026, 12, 1));

        await viewModel().save(name: 'Netflix', priceText: '54990');

        final sub = repo.added.single;
        expect(sub.status, SubscriptionStatus.active);
        expect(sub.trialStartDate, isNull);
        expect(sub.trialEndDate, isNull);
        expect(sub.priceAfterTrialIdr, isNull);
      },
    );

    group('mode ubah', () {
      final trial = testSubscription(
        id: 8,
        status: SubscriptionStatus.trial,
        nextPaymentDate: DateTime.utc(2026, 11, 24),
        trialStartDate: DateTime.utc(2026, 11, 10),
        trialEndDate: DateTime.utc(2026, 11, 24),
        priceAfterTrialIdr: 54990,
      ).copyWith(categoryId: () => 2, reminderDaysBefore: () => 7);

      setUp(() => repo.stored.add(trial));

      test('memuat data trial ke form', () async {
        final state = await loaded(8);

        expect(state.isTrial, isTrue);
        expect(state.trialStartDate, DateTime.utc(2026, 11, 10));
        expect(state.trialEndDate, DateTime.utc(2026, 11, 24));
        expect(state.initialPriceText, '54.990');
        expect(state.categoryId, 2);
        expect(state.reminderDaysBefore, 7);
      });

      test('toggle terkunci', () async {
        await loaded(8);
        expect(() => viewModel(8).setTrial(false), throwsStateError);

        repo.stored.add(testSubscription(id: 5));
        await loaded(5);
        expect(form(5).isTrial, isFalse);
        expect(() => viewModel(5).setTrial(true), throwsStateError);
      });

      // Keputusan 3.3c: tanggal lama di luar rentang tetap bisa dipilih.
      test('rentang diperlebar oleh tanggal lama', () async {
        repo.stored.add(
          testSubscription(
            id: 9,
            status: SubscriptionStatus.trial,
            trialStartDate: DateTime.utc(2025, 1, 1),
            trialEndDate: DateTime.utc(2026, 11, 5),
            priceAfterTrialIdr: 54990,
          ),
        );
        final state = await loaded(9);

        expect(state.firstTrialStartDate, DateTime.utc(2025, 1, 1));
        expect(state.firstTrialEndDate, DateTime.utc(2026, 11, 5));
        // Tanggal lama yang masih di rentang tidak mengubah batasnya.
        expect(
          (await loaded(8)).firstTrialStartDate,
          DateTime.utc(2025, 11, 17),
        );
        expect((await loaded(8)).firstTrialEndDate, today);
      });

      // BR-06, BR-09: harga ganda dan anchor diturunkan ulang; status dan
      // statusChangedAt tetap.
      test('simpan memakai update dengan isi trial baru', () async {
        await loaded(8);
        viewModel(8)
          ..setBillingPeriod(BillingPeriod.yearly)
          ..setTrialEndDate(DateTime.utc(2026, 12, 31))
          ..setCategory(null);

        final saved = await viewModel(8)
            .save(name: 'Spotify Family', priceText: '86.990');

        expect(saved, isTrue);
        expect(repo.added, isEmpty);
        expect(
          repo.updated.single,
          trial.copyWith(
            name: 'Spotify Family',
            priceIdr: 86990,
            priceAfterTrialIdr: () => 86990,
            billingPeriod: BillingPeriod.yearly,
            billingDay: 31,
            billingMonth: () => 12,
            nextPaymentDate: DateTime.utc(2026, 12, 31),
            trialEndDate: () => DateTime.utc(2026, 12, 31),
            categoryId: () => null,
          ),
        );
        expect(repo.updated.single.status, SubscriptionStatus.trial);
        expect(repo.updated.single.statusChangedAt, trial.statusChangedAt);
      });
    });
  });

  group('pilihan cepat tanggal (tugas 7.5 R2)', () {
    group('tanggal tagihan (BR-13)', () {
      test('dihitung dari hari ini: 27 Nov 2026 + 7 = 4 Des 2026', () async {
        useToday(DateTime.utc(2026, 11, 27));
        final state = await loaded();

        expect(state.paymentQuickPicks, [
          (days: 7, date: DateTime.utc(2026, 12, 4)),
          (days: 30, date: DateTime.utc(2026, 12, 27)),
        ]);
      });

      test('mingguan: "30 hari lagi" disembunyikan', () async {
        await loaded();
        viewModel().setBillingPeriod(BillingPeriod.weekly);

        // BR-13: batas mingguan hari ini + 7, jadi 7 tepat di batas.
        expect(form().paymentQuickPicks, [
          (days: 7, date: DateTime.utc(2026, 11, 24)),
        ]);
      });

      // BR-13 dengan potongan akhir bulan BR-03: 31 Jan + 1 bulan = 28 Feb.
      test('Februari: + 30 melewati 28 Feb disembunyikan', () async {
        useToday(DateTime.utc(2027, 1, 31));
        final state = await loaded();

        expect(state.lastPaymentDate, DateTime.utc(2027, 2, 28));
        expect(state.paymentQuickPicks, [
          (days: 7, date: DateTime.utc(2027, 2, 7)),
        ]);
      });

      test('Februari: + 30 tepat 28 Feb tetap tampil', () async {
        useToday(DateTime.utc(2027, 1, 29));
        final state = await loaded();

        expect(state.paymentQuickPicks.last, (
          days: 30,
          date: DateTime.utc(2027, 2, 28),
        ));
      });

      test('setiap pilihan bisa dipilih lewat setNextPaymentDate', () async {
        await loaded();
        for (final pick in form().paymentQuickPicks) {
          viewModel().setNextPaymentDate(pick.date);
          expect(form().nextPaymentDate, pick.date);
        }
      });
    });

    group('tanggal berakhir trial (BR-06)', () {
      test(
        'dihitung dari tanggal mulai: 27 Nov 2026 + 14 = 11 Des 2026',
        () async {
          useToday(DateTime.utc(2026, 11, 27));
          await loaded();
          viewModel().setTrial(true);

          expect(form().trialEndQuickPicks, [
            (days: 7, date: DateTime.utc(2026, 12, 4)),
            (days: 14, date: DateTime.utc(2026, 12, 11)),
            (days: 30, date: DateTime.utc(2026, 12, 27)),
          ]);
        },
      );

      test(
        'mulai 10 hari lalu: "7 hari" (sudah lewat) disembunyikan',
        () async {
          await loaded();
          viewModel()
            ..setTrial(true)
            ..setTrialStartDate(DateTime.utc(2026, 11, 7));

          expect(form().trialEndQuickPicks.map((pick) => pick.days), [14, 30]);
        },
      );

      test('mulai jauh di masa lalu: semua disembunyikan', () async {
        await loaded();
        viewModel()
          ..setTrial(true)
          ..setTrialStartDate(DateTime.utc(2026, 1, 21));

        expect(form().trialEndQuickPicks, isEmpty);
      });

      test('mode ubah: trial lama memakai batas yang diperlebar', () async {
        repo.stored.add(
          testSubscription(
            id: 9,
            status: SubscriptionStatus.trial,
            trialStartDate: DateTime.utc(2025, 1, 1),
            trialEndDate: DateTime.utc(2026, 11, 5),
            priceAfterTrialIdr: 54990,
          ),
        );
        final state = await loaded(9);

        // Batas awal 5 Nov 2026; 1 Jan 2025 + 30 hari masih jauh sebelumnya.
        expect(state.trialEndQuickPicks, isEmpty);
      });

      test('setiap pilihan bisa dipilih lewat setTrialEndDate', () async {
        await loaded();
        viewModel().setTrial(true);
        for (final pick in form().trialEndQuickPicks) {
          viewModel().setTrialEndDate(pick.date);
          expect(form().trialEndDate, pick.date);
          expect(form().isTrialPeriodValid, isTrue);
        }
      });
    });

    group('tanggal mulai trial terisi otomatis', () {
      test('sakelar dinyalakan: tanggal mulai hari ini', () async {
        await loaded();
        viewModel().setTrial(true);

        expect(form().trialStartDate, today);
      });

      test('tanggal mulai yang sudah dipilih tidak diganti', () async {
        await loaded();
        viewModel()
          ..setTrial(true)
          ..setTrialStartDate(DateTime.utc(2026, 11, 1))
          ..setTrial(false)
          ..setTrial(true);

        expect(form().trialStartDate, DateTime.utc(2026, 11, 1));
      });
    });
  });

  group('izin notifikasi (BR-07)', () {
    test('pengingat aktif → izin diminta sebelum disimpan', () async {
      await loaded();
      viewModel()
        ..setNextPaymentDate(today)
        ..setReminderDays(3);
      int? addedWhenRequested;
      permission.onRequest = () => addedWhenRequested = repo.added.length;

      await viewModel().save(name: 'Spotify', priceText: '54990');

      expect(permission.requests, 1);
      expect(addedWhenRequested, 0);
      expect(repo.added, hasLength(1));
    });

    test('pengingat mati → izin tidak diminta', () async {
      await loaded();
      viewModel()
        ..setNextPaymentDate(today)
        ..setReminderDays(null);

      await viewModel().save(name: 'Netflix', priceText: '54990');

      expect(permission.requests, 0);
      expect(repo.added, hasLength(1));
    });

    // BR-06: TRIAL selalu punya pengingat H-2 dan H-0.
    test('TRIAL dengan pengingat tagihan mati → izin tetap diminta', () async {
      await loaded();
      viewModel()
        ..setReminderDays(null)
        ..setTrial(true)
        ..setTrialEndDate(DateTime.utc(2026, 12, 10));

      await viewModel().save(name: 'Netflix', priceText: '54990');

      expect(permission.requests, 1);
    });

    test('izin ditolak → tetap disimpan', () async {
      permission.result = PermissionRequestResult.denied;
      await loaded();
      viewModel().setNextPaymentDate(today);

      final saved = await viewModel().save(name: 'Spotify', priceText: '54990');

      expect(saved, isTrue);
      expect(repo.added, hasLength(1));
    });

    test('mode ubah dengan pengingat aktif → izin diminta', () async {
      repo.stored.add(
        testSubscription(id: 5).copyWith(reminderDaysBefore: () => 3),
      );
      await loaded(5);

      await viewModel(5).save(name: 'Spotify', priceText: '54990');

      expect(permission.requests, 1);
      expect(repo.updated, hasLength(1));
    });

    test('isian tidak valid → izin tidak diminta', () async {
      await loaded();

      await expectLater(
        viewModel().save(name: '', priceText: '54990'),
        throwsArgumentError,
      );
      expect(permission.requests, 0);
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
