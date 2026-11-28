import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/services/settings_service.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';
import 'package:subscription_tracker/ui/dashboard/view_models/dashboard_view_model.dart';

import '../../fakes/fake_settings_service.dart';
import '../../fakes/fake_subscription_repository.dart';
import '../../helpers/test_providers.dart';

void main() {
  final today = DateTime.utc(2026, 11, 17);

  setUpAll(() => initializeDateFormatting('id_ID'));

  DashboardSummary summaryOf(List<Subscription> subscriptions) =>
      DashboardSummary.from(subscriptions, today: today);

  /// TRIAL contoh yang berakhir [daysLeft] hari dari [today].
  Subscription trial({
    required int id,
    required String name,
    required int daysLeft,
  }) => testSubscription(
    id: id,
    name: name,
    status: SubscriptionStatus.trial,
    trialStartDate: DateTime.utc(2026, 11, 1),
    trialEndDate: today.add(Duration(days: daysLeft)),
    priceAfterTrialIdr: 54990,
  );

  group('DashboardSummary.from', () {
    // BR-01, TC-08: Rp100.000 bulanan + Rp1.200.000 tahunan.
    test('TC-08: total bulanan Rp200.000, tahunan Rp2.400.000', () {
      final summary = summaryOf([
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
      final summary = summaryOf([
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
      final summary = summaryOf([
        testSubscription(status: SubscriptionStatus.paused),
      ]);

      expect(summary.monthlyLabel, 'Rp0');
      expect(summary.annualLabel, 'Rp0');
      expect(summary.hasSubscriptions, isTrue);
    });

    // US-07 AC4.
    test('daftar kosong: Rp0 dan hasSubscriptions false', () {
      final summary = summaryOf([]);

      expect(summary.monthlyLabel, 'Rp0');
      expect(summary.annualLabel, 'Rp0');
      expect(summary.hasSubscriptions, isFalse);
      expect(summary.activeCount, 0);
      expect(summary.nearestTrial, isNull);
    });
  });

  group('ringkasan (tugas 4.2)', () {
    // BR-02: hanya ACTIVE yang terhitung aktif; TRIAL belum.
    test('activeCount hanya menghitung ACTIVE', () {
      final summary = summaryOf([
        testSubscription(id: 1),
        testSubscription(id: 2),
        trial(id: 3, name: 'Netflix', daysLeft: 3),
        testSubscription(id: 4, status: SubscriptionStatus.paused),
        testSubscription(id: 5, status: SubscriptionStatus.cancelled),
      ]);

      expect(summary.activeCount, 2);
    });

    test('trial terdekat = trialEndDate paling awal', () {
      final summary = summaryOf([
        trial(id: 1, name: 'Netflix', daysLeft: 10),
        trial(id: 2, name: 'YouTube Premium', daysLeft: 3),
        trial(id: 3, name: 'Disney+', daysLeft: 5),
      ]);

      final nearest = summary.nearestTrial;
      expect(nearest?.subscription.name, 'YouTube Premium');
      expect(nearest?.dueLabel, '3 hari lagi · berakhir 20 Nov 2026');
      expect(nearest?.priceAfterTrialLabel, 'Lalu Rp54.990 / bulan');
    });

    test('tanggal berakhir sama: id terkecil', () {
      final summary = summaryOf([
        trial(id: 7, name: 'Netflix', daysLeft: 3),
        trial(id: 4, name: 'Disney+', daysLeft: 3),
      ]);

      expect(summary.nearestTrial?.subscription.id, 4);
    });

    // Keputusan B: trial lewat yang belum dikonversi (BR-06) tetap tampil.
    test('trial yang sudah lewat tetap dipilih dengan label "Lewat"', () {
      final summary = summaryOf([
        trial(id: 1, name: 'Netflix', daysLeft: 5),
        trial(id: 2, name: 'Disney+', daysLeft: -2),
      ]);

      final nearest = summary.nearestTrial;
      expect(nearest?.subscription.name, 'Disney+');
      expect(nearest?.dueLabel, 'Lewat 2 hari · berakhir 15 Nov 2026');
    });

    test('trial berakhir hari ini', () {
      final summary = summaryOf([trial(id: 1, name: 'Netflix', daysLeft: 0)]);

      expect(summary.nearestTrial?.dueLabel, 'Hari ini · berakhir 17 Nov 2026');
    });

    // BR-06: trial dikenali dari status; ACTIVE hasil konversi tetap
    // menyimpan field trial tetapi bukan trial lagi.
    test('ACTIVE yang punya trialEndDate (sudah dikonversi) bukan trial', () {
      final summary = summaryOf([
        testSubscription(
          trialStartDate: DateTime.utc(2026, 10, 1),
          trialEndDate: DateTime.utc(2026, 11, 18),
          priceAfterTrialIdr: 54990,
          isConverted: true,
        ),
      ]);

      expect(summary.nearestTrial, isNull);
      expect(summary.activeCount, 1);
    });

    test(
      'TRIAL tanpa trialEndDate dilewati; total dan ringkasan tetap ada',
      () {
        final summary = summaryOf([
          testSubscription(id: 1, priceIdr: 100000),
          testSubscription(
            id: 2,
            name: 'Rusak',
            status: SubscriptionStatus.trial,
            priceAfterTrialIdr: 54990,
          ),
          trial(id: 3, name: 'Netflix', daysLeft: 6),
        ]);

        expect(summary.monthlyIdr, 100000);
        expect(summary.activeCount, 1);
        expect(summary.nearestTrial?.subscription.name, 'Netflix');
      },
    );

    test('hanya TRIAL tanpa trialEndDate: tidak ada trial terdekat', () {
      final summary = summaryOf([
        testSubscription(status: SubscriptionStatus.trial),
      ]);

      expect(summary.nearestTrial, isNull);
      expect(summary.monthlyLabel, 'Rp0');
    });

    test('TRIAL tanpa harga setelah trial: label harga null', () {
      final summary = summaryOf([
        testSubscription(
          status: SubscriptionStatus.trial,
          trialEndDate: DateTime.utc(2026, 11, 20),
        ),
      ]);

      expect(summary.nearestTrial?.priceAfterTrialLabel, isNull);
    });
  });

  group('DashboardViewModel', () {
    late FakeSubscriptionRepository repo;
    late ProviderContainer container;

    setUp(() {
      repo = FakeSubscriptionRepository();
      container = createTestContainer(
        overrides: [
          subscriptionRepositoryProvider.overrideWithValue(repo),
          todayProvider.overrideWithValue(today),
        ],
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

    test('trial terdekat dihitung dari todayProvider', () async {
      repo.emit([trial(id: 1, name: 'Netflix', daysLeft: 3)]);

      final summary = await container.read(dashboardViewModelProvider.future);

      expect(summary.nearestTrial?.dueLabel, startsWith('3 hari lagi'));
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

  group('petunjuk langganan pertama (tugas 7.5b)', () {
    const key = SettingsService.hasSavedSubscriptionKey;
    late FakeSubscriptionRepository repo;
    late ProviderContainer container;

    tearDown(() async {
      container.dispose();
      await repo.close();
    });

    /// [settings] menggantikan service asli; tanpa itu shared_preferences
    /// palsu diisi [prefs].
    void createContainer({
      Map<String, Object> prefs = const {},
      SettingsService? settings,
    }) {
      repo = FakeSubscriptionRepository();
      container = createTestContainer(
        sharedPreferences: prefs,
        overrides: [
          subscriptionRepositoryProvider.overrideWithValue(repo),
          todayProvider.overrideWithValue(today),
          if (settings != null)
            settingsServiceProvider.overrideWithValue(settings),
        ],
        retry: (_, _) => null,
      );
      container.listen(dashboardViewModelProvider, (_, _) {});
    }

    Future<DashboardSummary> emit(List<Subscription> subscriptions) async {
      repo.emit(subscriptions);
      await Future<void>.delayed(Duration.zero);
      return container.read(dashboardViewModelProvider).requireValue;
    }

    Future<bool?> storedFlag() async =>
        (await SharedPreferences.getInstance()).getBool(key);

    test('kosong dan belum pernah menyimpan → petunjuk tampil', () async {
      createContainer();

      expect((await emit([])).showFirstSubscriptionHint, isTrue);
    });

    test('kosong tetapi penanda sudah ada → petunjuk tidak tampil', () async {
      createContainer(prefs: {key: true});

      expect((await emit([])).showFirstSubscriptionHint, isFalse);
    });

    test('pengguna lama: ada langganan tanpa penanda → penanda diisi, '
        'petunjuk tidak tampil setelah semua dihapus', () async {
      createContainer();

      expect(
        (await emit([testSubscription()])).showFirstSubscriptionHint,
        isFalse,
      );
      expect(await storedFlag(), isTrue);
      expect((await emit([])).showFirstSubscriptionHint, isFalse);
    });

    test(
      'penanda gagal dibaca → ringkasan tetap tampil tanpa petunjuk',
      () async {
        createContainer(
          settings: FakeSettingsService()
            ..hasSavedReadError = StateError('prefs rusak'),
        );

        final summary = await emit([]);

        expect(container.read(dashboardViewModelProvider).hasError, isFalse);
        expect(summary.showFirstSubscriptionHint, isFalse);
        expect(summary.monthlyLabel, 'Rp0');
      },
    );

    test('penanda gagal ditulis → ringkasan tetap tampil', () async {
      final settings = FakeSettingsService()
        ..markSavedError = StateError('prefs penuh');
      createContainer(settings: settings);

      final summary = await emit([testSubscription(priceIdr: 100000)]);

      expect(container.read(dashboardViewModelProvider).hasError, isFalse);
      expect(summary.monthlyIdr, 100000);
      expect(settings.hasSaved, isFalse);
    });
  });
}
