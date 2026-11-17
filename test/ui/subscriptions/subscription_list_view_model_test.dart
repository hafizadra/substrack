import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';
import 'package:subscription_tracker/ui/subscriptions/view_models/subscription_list_view_model.dart';

import '../../fakes/fake_subscription_repository.dart';
import '../../helpers/test_providers.dart';

void main() {
  final today = DateTime.utc(2026, 11, 17);

  setUpAll(() => initializeDateFormatting('id_ID'));

  group('SubscriptionListItem.from', () {
    SubscriptionListItem itemOf(
      SubscriptionStatus status, {
      BillingPeriod billingPeriod = BillingPeriod.monthly,
    }) => SubscriptionListItem.from(
      testSubscription(status: status, billingPeriod: billingPeriod),
      today: today,
    );

    // BR-12: format rupiah dan sisa hari.
    test('ACTIVE: harga per siklus dan sisa hari ke tagihan berikutnya', () {
      final item = itemOf(SubscriptionStatus.active);

      expect(item.priceLabel, 'Rp54.990 / bulan');
      expect(item.dueLabel, '3 hari lagi · 20 Nov 2026');
      expect(item.statusLabel, isNull);
      expect(item.statusChangedLabel, isNull);
      expect(item.isInactive, isFalse);
    });

    test('akhiran harga mengikuti siklus', () {
      expect(
        itemOf(
          SubscriptionStatus.active,
          billingPeriod: BillingPeriod.weekly,
        ).priceLabel,
        'Rp54.990 / minggu',
      );
      expect(
        itemOf(
          SubscriptionStatus.active,
          billingPeriod: BillingPeriod.quarterly,
        ).priceLabel,
        'Rp54.990 / 3 bulan',
      );
      expect(
        itemOf(
          SubscriptionStatus.active,
          billingPeriod: BillingPeriod.yearly,
        ).priceLabel,
        'Rp54.990 / tahun',
      );
    });

    // BR-12: tanggal yang belum di-roll-forward (BR-03) tetap diberi label.
    test('ACTIVE dengan tanggal lewat: "Lewat X hari"', () {
      final item = SubscriptionListItem.from(
        testSubscription(nextPaymentDate: DateTime.utc(2026, 11, 15)),
        today: today,
      );

      expect(item.dueLabel, 'Lewat 2 hari · 15 Nov 2026');
    });

    test('ACTIVE jatuh tempo hari ini', () {
      final item = SubscriptionListItem.from(
        testSubscription(nextPaymentDate: today),
        today: today,
      );

      expect(item.dueLabel, 'Hari ini · 17 Nov 2026');
    });

    // BR-06: label trial dari status TRIAL, sisa hari dari trialEndDate,
    // harga = harga setelah trial.
    test('TRIAL: label "Trial" dan sisa hari ke trialEndDate', () {
      final item = SubscriptionListItem.from(
        testSubscription(
          status: SubscriptionStatus.trial,
          nextPaymentDate: DateTime.utc(2026, 12, 31),
          trialStartDate: DateTime.utc(2026, 11, 1),
          trialEndDate: DateTime.utc(2026, 11, 18),
          priceAfterTrialIdr: 54990,
        ),
        today: today,
      );

      expect(item.statusLabel, 'Trial');
      expect(item.priceLabel, 'Rp54.990 / bulan setelah trial');
      expect(item.dueLabel, 'Besok · trial berakhir 18 Nov 2026');
      expect(item.statusChangedLabel, isNull);
      expect(item.isInactive, isFalse);
    });

    // BR-06: field trial tetap tersimpan setelah konversi; bukan trial lagi.
    test('hasil konversi trial (ACTIVE) tidak berlabel "Trial"', () {
      final item = SubscriptionListItem.from(
        testSubscription(
          trialStartDate: DateTime.utc(2026, 10, 1),
          trialEndDate: DateTime.utc(2026, 10, 20),
          priceAfterTrialIdr: 54990,
          isConverted: true,
        ),
        today: today,
      );

      expect(item.statusLabel, isNull);
      expect(item.dueLabel, '3 hari lagi · 20 Nov 2026');
    });

    test('TRIAL tanpa trialEndDate ditolak (data rusak)', () {
      expect(
        () => SubscriptionListItem.from(
          testSubscription(
            status: SubscriptionStatus.trial,
            priceAfterTrialIdr: 54990,
          ),
          today: today,
        ),
        throwsArgumentError,
      );
    });

    // BR-02: PAUSED, CANCELLED, EXPIRED tidak menunggu tagihan.
    test('PAUSED, CANCELLED, EXPIRED: label status tanpa hitungan hari', () {
      final labels = {
        SubscriptionStatus.paused: 'Dijeda',
        SubscriptionStatus.cancelled: 'Dibatalkan',
        SubscriptionStatus.expired: 'Berakhir',
      };
      for (final MapEntry(key: status, value: label) in labels.entries) {
        final item = itemOf(status);

        expect(item.statusLabel, label, reason: status.name);
        expect(item.dueLabel, isNull, reason: status.name);
        expect(
          item.statusChangedLabel,
          'Sejak 1 Nov 2026',
          reason: status.name,
        );
        expect(item.priceLabel, 'Rp54.990 / bulan', reason: status.name);
        expect(item.isInactive, isTrue, reason: status.name);
      }
    });
  });

  group('SubscriptionListViewModel', () {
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
      container.listen(subscriptionListViewModelProvider, (_, _) {});
    });

    tearDown(() async {
      container.dispose();
      await repo.close();
    });

    test('loading sampai repository mengirim data pertama', () {
      expect(
        container.read(subscriptionListViewModelProvider),
        isA<AsyncLoading<SubscriptionListState>>(),
      );
    });

    test('memakai urutan repository dan tanggal dari todayProvider', () async {
      repo.emit([
        testSubscription(id: 1, name: 'Spotify'),
        testSubscription(
          id: 2,
          name: 'Netflix',
          nextPaymentDate: DateTime.utc(2026, 11, 27),
        ),
      ]);

      final items = (await container.read(
        subscriptionListViewModelProvider.future,
      )).items;

      expect(items.map((i) => i.subscription.name), ['Spotify', 'Netflix']);
      expect(items.map((i) => i.dueLabel), [
        '3 hari lagi · 20 Nov 2026',
        '10 hari lagi · 27 Nov 2026',
      ]);
    });

    test('state berubah setiap kali watchAll mengirim daftar baru', () async {
      repo.emit([testSubscription(name: 'Spotify')]);
      await container.read(subscriptionListViewModelProvider.future);

      repo.emit([
        testSubscription(name: 'Spotify', priceIdr: 59990),
        testSubscription(id: 2, name: 'Netflix'),
      ]);
      await Future<void>.delayed(Duration.zero);

      final items = container
          .read(subscriptionListViewModelProvider)
          .value
          ?.items;
      expect(items?.map((i) => i.priceLabel), [
        'Rp59.990 / bulan',
        'Rp54.990 / bulan',
      ]);
    });

    test('error dari repository menjadi AsyncError', () async {
      repo.emitError(StateError('database rusak'));
      await Future<void>.delayed(Duration.zero);

      expect(
        container.read(subscriptionListViewModelProvider).hasError,
        isTrue,
      );
    });

    test('retry mendengarkan watchAll lagi', () async {
      repo.emitError(StateError('database rusak'));
      await Future<void>.delayed(Duration.zero);
      expect(repo.watchAllCount, 1);

      container.read(subscriptionListViewModelProvider.notifier).retry();
      container.read(subscriptionListViewModelProvider);
      repo.emit([testSubscription()]);
      await Future<void>.delayed(Duration.zero);

      expect(repo.watchAllCount, 2);
      expect(
        container.read(subscriptionListViewModelProvider).value?.items,
        hasLength(1),
      );
    });

    group('filter Aktif | Tidak aktif', () {
      final all = [
        testSubscription(id: 1, name: 'Spotify'),
        testSubscription(
          id: 2,
          name: 'Canva',
          status: SubscriptionStatus.trial,
          trialStartDate: DateTime.utc(2026, 11, 1),
          trialEndDate: DateTime.utc(2026, 11, 19),
          priceAfterTrialIdr: 54990,
        ),
        testSubscription(
          id: 3,
          name: 'Netflix',
          status: SubscriptionStatus.paused,
        ).copyWith(statusChangedAt: DateTime.utc(2026, 11, 5)),
        testSubscription(
          id: 4,
          name: 'Disney+',
          status: SubscriptionStatus.cancelled,
        ).copyWith(statusChangedAt: DateTime.utc(2026, 11, 12)),
        testSubscription(
          id: 5,
          name: 'Vidio',
          status: SubscriptionStatus.expired,
        ).copyWith(statusChangedAt: DateTime.utc(2026, 11, 5)),
      ];

      SubscriptionListState current() =>
          container.read(subscriptionListViewModelProvider).requireValue;

      List<String> names() => [
        for (final i in current().items) i.subscription.name,
      ];

      // US-06 AC2: bawaan "Aktif" = ACTIVE dan TRIAL.
      test('bawaan Aktif: ACTIVE dan TRIAL saja', () async {
        repo.emit(all);
        await container.read(subscriptionListViewModelProvider.future);

        expect(current().filter, SubscriptionListFilter.active);
        expect(names(), ['Spotify', 'Canva']);
      });

      // US-06 AC2, BR-09: perubahan status terbaru di atas, lalu id.
      test(
        'Tidak aktif: PAUSED, CANCELLED, EXPIRED, terbaru di atas',
        () async {
          repo.emit(all);
          await container.read(subscriptionListViewModelProvider.future);

          container
              .read(subscriptionListViewModelProvider.notifier)
              .setFilter(SubscriptionListFilter.inactive);

          expect(current().filter, SubscriptionListFilter.inactive);
          expect(names(), ['Disney+', 'Netflix', 'Vidio']);
          expect(current().items.map((i) => i.statusChangedLabel), [
            'Sejak 12 Nov 2026',
            'Sejak 5 Nov 2026',
            'Sejak 5 Nov 2026',
          ]);
        },
      );

      test('ganti filter tidak mendengarkan watchAll lagi', () async {
        repo.emit(all);
        await container.read(subscriptionListViewModelProvider.future);
        final notifier = container.read(
          subscriptionListViewModelProvider.notifier,
        );

        notifier.setFilter(SubscriptionListFilter.inactive);
        notifier.setFilter(SubscriptionListFilter.active);

        expect(repo.watchAllCount, 1);
        expect(names(), ['Spotify', 'Canva']);
      });

      test('pilihan tetap saat watchAll mengirim daftar baru', () async {
        repo.emit(all);
        await container.read(subscriptionListViewModelProvider.future);
        container
            .read(subscriptionListViewModelProvider.notifier)
            .setFilter(SubscriptionListFilter.inactive);

        // Spotify dibatalkan hari ini: pindah ke "Tidak aktif", paling atas.
        repo.emit([
          all[0].copyWith(
            status: SubscriptionStatus.cancelled,
            statusChangedAt: today,
          ),
          ...all.skip(1),
        ]);
        await Future<void>.delayed(Duration.zero);

        expect(current().filter, SubscriptionListFilter.inactive);
        expect(names(), ['Spotify', 'Disney+', 'Netflix', 'Vidio']);
      });

      test('pilihan dipilih saat loading dipakai setelah data tiba', () async {
        container
            .read(subscriptionListViewModelProvider.notifier)
            .setFilter(SubscriptionListFilter.inactive);
        expect(
          container.read(subscriptionListViewModelProvider).isLoading,
          isTrue,
        );

        repo.emit(all);
        await container.read(subscriptionListViewModelProvider.future);

        expect(current().filter, SubscriptionListFilter.inactive);
      });

      test('daftar kosong per filter', () async {
        repo.emit([all[0]]);
        await container.read(subscriptionListViewModelProvider.future);
        expect(current().items, hasLength(1));

        container
            .read(subscriptionListViewModelProvider.notifier)
            .setFilter(SubscriptionListFilter.inactive);

        expect(current().items, isEmpty);
      });
    });
  });
}
