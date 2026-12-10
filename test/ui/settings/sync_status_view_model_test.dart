import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/repositories/sync_status_store.dart';
import 'package:subscription_tracker/data/services/subscription_sync_service.dart';
import 'package:subscription_tracker/data/services/sync_prefs.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';
import 'package:subscription_tracker/ui/settings/view_models/sync_status_view_model.dart';

import '../../fakes/fake_subscription_server.dart';
import '../../fakes/sync_dtos.dart';
import '../../helpers/test_providers.dart';

// Tugas B.3.5: status sinkron dan tombol "Sinkronkan sekarang" di bagian Akun
// (SY-8, SY-10).

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  final today = DateTime.utc(2026, 12, 10);

  group('lastSyncedLabel', () {
    test('belum pernah', () {
      expect(lastSyncedLabel(null, today: today), 'Belum pernah disinkronkan');
    });

    test('hari ini, kemarin, tanggal lain, tahun lain', () {
      expect(
        lastSyncedLabel(DateTime(2026, 12, 10, 14, 5), today: today),
        'Terakhir disinkronkan hari ini, 14.05',
      );
      expect(
        lastSyncedLabel(DateTime(2026, 12, 9, 23, 59), today: today),
        'Terakhir disinkronkan kemarin, 23.59',
      );
      expect(
        lastSyncedLabel(DateTime(2026, 12, 8, 7, 0), today: today),
        'Terakhir disinkronkan 8 Des, 07.00',
      );
      expect(
        lastSyncedLabel(DateTime(2025, 12, 31, 9, 30), today: today),
        'Terakhir disinkronkan 31 Des 2025, 09.30',
      );
    });
  });

  group('syncNowMessage (SY-10: hanya untuk tombol manual)', () {
    test('berhasil', () {
      expect(syncNowMessage(const SyncReport()), 'Sinkronisasi selesai.');
    });

    test('offline dan 5xx memakai teks B.2', () {
      for (final stop in [SyncStop.unreachable, SyncStop.serverError]) {
        expect(
          syncNowMessage(SyncReport(stoppedBy: stop)),
          'Server tidak dapat dihubungi. Periksa koneksi lalu coba lagi.',
        );
      }
    });

    test('jawaban tak terduga', () {
      expect(
        syncNowMessage(const SyncReport(stoppedBy: SyncStop.unexpected)),
        'Sinkronisasi gagal. Coba lagi nanti.',
      );
    });

    test('401 dan belum masuk: tanpa pesan (ditangani router)', () {
      expect(
        syncNowMessage(const SyncReport(stoppedBy: SyncStop.sessionExpired)),
        isNull,
      );
      expect(syncNowMessage(null), isNull);
    });
  });

  group('SyncStatus teks', () {
    test('jumlah 0 tidak ditampilkan', () {
      final status = SyncStatus(
        counts: const SyncCounts(),
        lastSyncedAt: null,
        today: today,
      );
      expect(status.pendingText, isNull);
      expect(status.failedText, isNull);
    });

    test('jumlah belum terkirim dan gagal', () {
      final status = SyncStatus(
        counts: const SyncCounts(pending: 3, failed: 1),
        lastSyncedAt: null,
        today: today,
      );
      expect(status.pendingText, '3 perubahan belum terkirim');
      expect(status.failedText, '1 langganan gagal disinkronkan');
    });
  });

  group('ViewModel', () {
    late FakeSubscriptionServer server;
    late ProviderContainer container;

    Subscription netflix() => Subscription(
      name: 'Netflix',
      priceIdr: 54990,
      billingPeriod: BillingPeriod.monthly,
      billingDay: 15,
      nextPaymentDate: DateTime.utc(2030, 1, 15),
      status: SubscriptionStatus.active,
      statusChangedAt: DateTime.utc(2026, 12, 1),
      createdAt: DateTime(2000),
      updatedAt: DateTime(2000),
    );

    setUp(() {
      server = FakeSubscriptionServer();
      container = createTestContainer(
        httpAdapter: server,
        sharedPreferences: {
          SyncPrefs.lastSyncedAtKey: DateTime(
            2026,
            12,
            9,
            8,
          ).millisecondsSinceEpoch,
        },
        overrides: [todayProvider.overrideWithValue(today)],
      );
      container.listen(syncStatusViewModelProvider, (_, _) {});
      // Di aplikasi tile memantau keduanya; tanpa pendengar, provider
      // autoDispose dibuang di tengah putaran.
      container.listen(syncNowViewModelProvider, (_, _) {});
    });

    tearDown(() => container.dispose());

    Future<SyncStatus> status() async {
      await pumpEventQueue();
      return container.read(syncStatusViewModelProvider.future);
    }

    test('membaca waktu tersimpan dan jumlah belum terkirim', () async {
      await container.read(subscriptionRepositoryProvider).add(netflix());

      final current = await status();

      expect(current.lastSyncedText, 'Terakhir disinkronkan kemarin, 08.00');
      expect(current.pendingText, '1 perubahan belum terkirim');
    });

    test('tombol berhasil: isSyncing selama putaran, lalu pesan; jumlah '
        'hilang dan waktu diperbarui', () async {
      await container.read(subscriptionRepositoryProvider).add(netflix());
      await status();
      final hold = server.hold('POST');

      final done = container.read(syncNowViewModelProvider.notifier).sync();
      await hold.reached;
      expect(container.read(syncNowViewModelProvider).isSyncing, isTrue);
      hold.release();
      await done;

      final now = container.read(syncNowViewModelProvider);
      expect(now.isSyncing, isFalse);
      expect(now.message, 'Sinkronisasi selesai.');
      final current = await status();
      expect(current.pendingText, isNull);
      expect(current.lastSyncedAt?.day, DateTime.now().day);
    });

    test(
      'tombol saat offline: pesan B.2, jumlah dan waktu tetap (SY-10)',
      () async {
        await container.read(subscriptionRepositoryProvider).add(netflix());
        server.offline = true;

        await container.read(syncNowViewModelProvider.notifier).sync();

        expect(
          container.read(syncNowViewModelProvider).message,
          'Server tidak dapat dihubungi. Periksa koneksi lalu coba lagi.',
        );
        final current = await status();
        expect(current.pendingText, '1 perubahan belum terkirim');
        expect(current.lastSyncedText, 'Terakhir disinkronkan kemarin, 08.00');
      },
    );

    test('langganan yang ditolak server dihitung gagal (SY-8)', () async {
      await container
          .read(subscriptionRepositoryProvider)
          .add(
            netflix().copyWith(
              billingPeriod: BillingPeriod.yearly,
              billingMonth: () => null,
            ),
          );

      await container.read(syncNowViewModelProvider.notifier).sync();

      final current = await status();
      expect(current.failedText, '1 langganan gagal disinkronkan');
      expect(current.pendingText, isNull);
    });

    // B.3.7: pengganti test baris debug yang dihapus. Tombol memakai
    // SyncTrigger → syncAndPull sungguhan, jadi juga menarik (SY-4).
    test('tombol menarik langganan dari server (SY-4)', () async {
      server.addOnServer(
        dataJson(
          serverDto(id: 0, clientRef: 'perangkat-lain', name: 'Spotify'),
        ),
        clientRef: 'perangkat-lain',
      );

      await container.read(syncNowViewModelProvider.notifier).sync();

      expect(server.requests, ['GET /subscriptions']);
      expect(
        container.read(syncNowViewModelProvider).message,
        'Sinkronisasi selesai.',
      );
      final local = await container
          .read(subscriptionRepositoryProvider)
          .watchAll()
          .first;
      expect(local.map((s) => s.name), ['Spotify']);
    });
  });
}
