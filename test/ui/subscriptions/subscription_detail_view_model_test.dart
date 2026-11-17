import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';
import 'package:subscription_tracker/ui/subscriptions/view_models/subscription_detail_view_model.dart';

import '../../fakes/fake_category_repository.dart';
import '../../fakes/fake_subscription_repository.dart';
import '../../helpers/test_providers.dart';

void main() {
  final today = DateTime.utc(2026, 11, 17);

  setUpAll(() => initializeDateFormatting('id_ID'));

  group('SubscriptionDetail.from', () {
    SubscriptionDetail detailOf(
      SubscriptionStatus status, {
      int? categoryId,
      int? reminderDaysBefore = 3,
    }) => SubscriptionDetail.from(
      testSubscription(
        status: status,
        trialStartDate: status == SubscriptionStatus.trial
            ? DateTime.utc(2026, 11, 1)
            : null,
        trialEndDate: status == SubscriptionStatus.trial
            ? DateTime.utc(2026, 11, 19)
            : null,
        priceAfterTrialIdr: status == SubscriptionStatus.trial ? 54990 : null,
      ).copyWith(
        categoryId: () => categoryId,
        reminderDaysBefore: () => reminderDaysBefore,
      ),
      today: today,
      categories: testCategories,
    );

    // BR-12: format rupiah, tanggal, dan sisa hari; BR-04: teks pengingat.
    test('ACTIVE: biaya, siklus, status, tagihan, pengingat, kategori', () {
      final detail = detailOf(SubscriptionStatus.active, categoryId: 2);

      expect(detail.rows, [
        (label: 'Biaya', value: 'Rp54.990 / bulan'),
        (label: 'Siklus', value: 'Bulanan'),
        (label: 'Status', value: 'Aktif'),
        (label: 'Ditagih berikutnya', value: '3 hari lagi · 20 Nov 2026'),
        (label: 'Pengingat', value: '3 hari sebelum'),
        (label: 'Kategori', value: 'Musik'),
      ]);
      expect(detail.isDeleting, isFalse);
    });

    // BR-04: pengingat mati; US-02 AC5: Tanpa Kategori.
    test('pengingat mati dan tanpa kategori', () {
      final detail = detailOf(
        SubscriptionStatus.active,
        reminderDaysBefore: null,
      );

      expect(detail.rows, contains((label: 'Pengingat', value: 'Mati')));
      expect(
        detail.rows,
        contains((label: 'Kategori', value: 'Tanpa Kategori')),
      );
    });

    // BR-06: harga setelah trial, akhir trial, pengingat H-2 dan H-0.
    test('TRIAL: harga setelah trial, akhir trial, pengingat trial', () {
      final detail = detailOf(SubscriptionStatus.trial);

      expect(detail.rows, [
        (label: 'Biaya', value: 'Rp54.990 / bulan setelah trial'),
        (label: 'Siklus', value: 'Bulanan'),
        (label: 'Status', value: 'Trial'),
        (label: 'Trial berakhir', value: '2 hari lagi · 19 Nov 2026'),
        (label: 'Pengingat', value: '2 hari sebelum dan hari terakhir'),
        (label: 'Kategori', value: 'Tanpa Kategori'),
      ]);
    });

    // BR-02: status tidak aktif tidak ditagih dan tidak diingatkan.
    test('PAUSED, CANCELLED, EXPIRED tanpa baris tagihan dan pengingat', () {
      for (final status in [
        SubscriptionStatus.paused,
        SubscriptionStatus.cancelled,
        SubscriptionStatus.expired,
      ]) {
        final labels = detailOf(status).rows.map((row) => row.label);
        expect(labels, [
          'Biaya',
          'Siklus',
          'Status',
          'Kategori',
        ], reason: '$status');
      }
    });

    // BR-06: tombol pembatalan trial hanya untuk TRIAL.
    test('canCancelTrial hanya untuk TRIAL', () {
      for (final status in SubscriptionStatus.values) {
        expect(
          detailOf(status).canCancelTrial,
          status == SubscriptionStatus.trial,
          reason: status.name,
        );
      }
    });

    // US-06, tugas 5.2c: langganan tidak aktif tidak bisa diubah.
    test('canEdit hanya untuk ACTIVE dan TRIAL', () {
      for (final status in SubscriptionStatus.values) {
        expect(
          detailOf(status).canEdit,
          status == SubscriptionStatus.active ||
              status == SubscriptionStatus.trial,
          reason: status.name,
        );
      }
    });

    test('siklus tahunan', () {
      final detail = SubscriptionDetail.from(
        testSubscription(billingPeriod: BillingPeriod.yearly),
        today: today,
        categories: testCategories,
      );

      expect(detail.rows.first, (label: 'Biaya', value: 'Rp54.990 / tahun'));
      expect(detail.rows[1], (label: 'Siklus', value: 'Tahunan'));
    });
  });

  group('SubscriptionDetailViewModel', () {
    late FakeSubscriptionRepository repo;
    late ProviderContainer container;
    final provider = subscriptionDetailViewModelProvider(1);

    setUp(() {
      repo = FakeSubscriptionRepository();
      container = createTestContainer(
        overrides: [
          subscriptionRepositoryProvider.overrideWithValue(repo),
          categoryRepositoryProvider.overrideWithValue(
            FakeCategoryRepository(),
          ),
          todayProvider.overrideWithValue(today),
        ],
        retry: (_, _) => null,
      );
      // Menjaga provider autoDispose tetap hidup selama test.
      container.listen(provider, (_, _) {});
    });

    tearDown(() async {
      container.dispose();
      await repo.close();
    });

    /// Menunggu `build` selesai memuat kategori dan mulai mendengarkan
    /// `watchAll`, lalu mengirim [subscriptions].
    Future<SubscriptionDetail?> emit(List<Subscription> subscriptions) async {
      await Future<void>.delayed(Duration.zero);
      repo.emit(subscriptions);
      return container.read(provider.future);
    }

    test('menampilkan langganan dengan id itu', () async {
      final detail = await emit([
        testSubscription(id: 2, name: 'Netflix'),
        testSubscription(id: 1, name: 'Spotify'),
      ]);

      expect(detail?.subscription.name, 'Spotify');
    });

    test('null bila id tidak ditemukan', () async {
      final detail = await emit([testSubscription(id: 2)]);

      expect(detail, isNull);
    });

    test('berubah otomatis saat data berubah', () async {
      await emit([testSubscription(priceIdr: 54990)]);

      repo.emit([testSubscription(priceIdr: 59990)]);
      await Future<void>.delayed(Duration.zero);

      expect(
        container.read(provider).requireValue?.rows.first.value,
        'Rp59.990 / bulan',
      );
    });

    test('menjadi null setelah langganan hilang dari daftar', () async {
      await emit([testSubscription()]);

      repo.emit([]);
      await Future<void>.delayed(Duration.zero);

      expect(container.read(provider).requireValue, isNull);
    });

    // US-05 AC2.
    test('delete menghapus lewat repository dan mengembalikan true', () async {
      await emit([testSubscription()]);

      final deleted = await container.read(provider.notifier).delete();

      expect(deleted, isTrue);
      expect(repo.deletedIds, [1]);
    });

    test('selama menghapus, kiriman "sudah tidak ada" dilewati', () async {
      await emit([testSubscription()]);

      await container.read(provider.notifier).delete();
      repo.emit([]);
      await Future<void>.delayed(Duration.zero);

      // Layar tetap menampilkan data lama sampai ditutup, bukan
      // "tidak ditemukan".
      final detail = container.read(provider).requireValue;
      expect(detail?.subscription.id, 1);
      expect(detail?.isDeleting, isTrue);
    });

    test('delete gagal: mengembalikan false dan tombol aktif lagi', () async {
      await emit([testSubscription()]);
      repo.deleteError = StateError('database rusak');

      final deleted = await container.read(provider.notifier).delete();

      expect(deleted, isFalse);
      expect(repo.deletedIds, isEmpty);
      expect(container.read(provider).requireValue?.isDeleting, isFalse);
    });

    test('delete sebelum data dimuat tidak menghapus apa pun', () async {
      final deleted = await container.read(provider.notifier).delete();

      expect(deleted, isFalse);
      expect(repo.deletedIds, isEmpty);
    });

    group('cancelTrial', () {
      Subscription trial({
        SubscriptionStatus status = SubscriptionStatus.trial,
      }) => testSubscription(
        status: status,
        trialStartDate: DateTime.utc(2026, 11, 10),
        trialEndDate: DateTime.utc(2026, 11, 24),
        priceAfterTrialIdr: 54990,
      );

      // BR-06, US-12 AC4; BR-09: statusChangedAt dari todayProvider.
      test('TRIAL → CANCELLED dengan statusChangedAt hari ini', () async {
        await emit([trial()]);

        final cancelled = await container.read(provider.notifier).cancelTrial();

        expect(cancelled, isTrue);
        expect(repo.updated, hasLength(1));
        final saved = repo.updated.single;
        expect(saved.status, SubscriptionStatus.cancelled);
        expect(saved.statusChangedAt, today);
        // Field trial tetap tersimpan sebagai riwayat.
        expect(saved.trialEndDate, DateTime.utc(2026, 11, 24));
        expect(container.read(provider).requireValue?.isCancellingTrial, false);
      });

      // BR-06: ketukan kedua aman (TrialResolver.cancel idempoten).
      test('sudah CANCELLED: true tanpa menulis ulang', () async {
        await emit([trial(status: SubscriptionStatus.cancelled)]);

        final cancelled = await container.read(provider.notifier).cancelTrial();

        expect(cancelled, isTrue);
        expect(repo.updated, isEmpty);
      });

      test('diketuk dua kali saat menyimpan: hanya satu update', () async {
        await emit([trial()]);
        final viewModel = container.read(provider.notifier);

        final results = await Future.wait([
          viewModel.cancelTrial(),
          viewModel.cancelTrial(),
        ]);

        expect(results, [isTrue, isFalse]);
        expect(repo.updated, hasLength(1));
      });

      test('selama menyimpan, isCancellingTrial true', () async {
        await emit([trial()]);

        final future = container.read(provider.notifier).cancelTrial();

        expect(container.read(provider).requireValue?.isCancellingTrial, true);
        await future;
      });

      test('update gagal: false dan tombol aktif lagi', () async {
        await emit([trial()]);
        repo.updateError = StateError('database rusak');

        final cancelled = await container.read(provider.notifier).cancelTrial();

        expect(cancelled, isFalse);
        expect(container.read(provider).requireValue?.isCancellingTrial, false);
      });

      test('status ACTIVE: false tanpa update', () async {
        await emit([testSubscription()]);

        final cancelled = await container.read(provider.notifier).cancelTrial();

        expect(cancelled, isFalse);
        expect(repo.updated, isEmpty);
      });

      test('sebelum data dimuat: false tanpa update', () async {
        final cancelled = await container.read(provider.notifier).cancelTrial();

        expect(cancelled, isFalse);
        expect(repo.updated, isEmpty);
      });
    });
  });
}
