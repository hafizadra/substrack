import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/services/subscription_sync_service.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/settings/view_models/sync_debug_view_model.dart';
import 'package:subscription_tracker/ui/settings/widgets/settings_screen.dart';
import 'package:subscription_tracker/ui/settings/widgets/sync_debug_tile.dart';

import '../../fakes/fake_subscription_server.dart';
import '../../helpers/test_providers.dart';

// Tugas B.3.3: baris debug "Sinkronkan (debug)" di Pengaturan, untuk uji
// manual sebelum ada pemicu otomatis (B.3.5).

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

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

  group('syncDebugMessage', () {
    test('berhasil, dengan pemberitahuan', () {
      expect(
        syncDebugMessage(const SyncReport(pushed: 2, failed: 1), const [
          SyncUpdatedElsewhere('Netflix'),
          SyncDeletedElsewhere('Spotify'),
        ]),
        'Terkirim 2 · gagal 1 · konflik 0\n'
        'Netflix diperbarui dari perangkat lain.\n'
        'Spotify sudah dihapus di perangkat lain.',
      );
    });

    test('konflik isi beda dihitung terpisah dari terkirim (SY-6)', () {
      expect(
        syncDebugMessage(const SyncReport(updatedElsewhere: 1), const [
          SyncUpdatedElsewhere('Spotify'),
        ]),
        'Terkirim 0 · gagal 0 · konflik 1\n'
        'Spotify diperbarui dari perangkat lain.',
      );
    });

    test('server tidak terjangkau dan 5xx memakai teks B.2 (SY-10)', () {
      for (final stop in [SyncStop.unreachable, SyncStop.serverError]) {
        expect(
          syncDebugMessage(SyncReport(stoppedBy: stop), const []),
          contains(
            'Server tidak dapat dihubungi. Periksa koneksi lalu coba lagi.',
          ),
        );
      }
    });

    test('setiap alasan berhenti punya teks', () {
      for (final stop in SyncStop.values) {
        expect(
          syncDebugMessage(SyncReport(stoppedBy: stop), const []).split('\n'),
          hasLength(2),
          reason: stop.name,
        );
      }
    });
  });

  test('ViewModel: isSyncing selama putaran, lalu ringkasan', () async {
    final server = FakeSubscriptionServer();
    final container = createTestContainer(httpAdapter: server);
    addTearDown(container.dispose);
    await container.read(subscriptionRepositoryProvider).add(netflix());
    final hold = server.hold('POST');
    final viewModel = container.read(syncDebugViewModelProvider.notifier);
    container.listen(syncDebugViewModelProvider, (_, _) {});

    final running = viewModel.sync();
    await hold.reached;
    expect(container.read(syncDebugViewModelProvider).isSyncing, isTrue);
    hold.release();
    await running;

    final state = container.read(syncDebugViewModelProvider);
    expect(state.isSyncing, isFalse);
    expect(state.message, 'Terkirim 1 · gagal 0 · konflik 0');
  });

  /// Mengetuk "Sinkronkan" dan menunggu putaran selesai. Putaran memakai
  /// query Drift sungguhan (butuh waktu nyata, `runAsync`) dan Dio (butuh
  /// jam palsu test maju, `pump` dengan durasi).
  Future<void> tapSync(WidgetTester tester) async {
    await tester.tap(find.text('Sinkronkan'));
    await tester.pump();
    expect(find.text('Sinkronkan'), findsNothing, reason: 'isSyncing');
    for (var i = 0; i < 50 && find.text('Sinkronkan').evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
  }

  Future<void> pumpTile(WidgetTester tester, FakeSubscriptionServer? server) =>
      tester.pumpWidget(
        testProviderScope(
          httpAdapter: server,
          child: const MaterialApp(home: Scaffold(body: SyncDebugTile())),
        ),
      );

  testWidgets(
    'tombol Sinkronkan: SnackBar berisi hasil (Android dan iOS)',
    (tester) async {
      await pumpTile(tester, FakeSubscriptionServer());

      expect(find.text('Sinkronkan (debug)'), findsOneWidget);
      await tapSync(tester);

      expect(find.text('Terkirim 0 · gagal 0 · konflik 0'), findsWidgets);
      expect(find.byType(SnackBar), findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('server mati: pesan "Server tidak dapat dihubungi…"', (
    tester,
  ) async {
    await pumpTile(tester, FakeSubscriptionServer()..offline = true);
    await tester.runAsync(() async {
      // Antrean harus berisi sesuatu supaya ada request.
      final element = tester.element(find.byType(SyncDebugTile));
      final container = ProviderScope.containerOf(element);
      await container.read(subscriptionRepositoryProvider).add(netflix());
    });

    await tapSync(tester);

    expect(find.textContaining('Server tidak dapat dihubungi'), findsWidgets);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('hanya tampil di alat debug Pengaturan', (tester) async {
    for (final show in [false, true]) {
      await tester.pumpWidget(
        testProviderScope(
          child: MaterialApp(home: SettingsScreen(showDebugTools: show)),
        ),
      );
      if (show) {
        await tester.scrollUntilVisible(find.text('Sinkronkan (debug)'), 100);
      }
      expect(
        find.text('Sinkronkan (debug)'),
        show ? findsOneWidget : findsNothing,
      );
    }
  });
}
