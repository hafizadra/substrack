import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/app.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/repositories/local_subscription_repository.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';
import 'package:subscription_tracker/ui/core/widgets/state_views.dart';
import 'package:subscription_tracker/ui/dashboard/widgets/nearest_trial_card.dart';
import 'package:subscription_tracker/ui/subscriptions/widgets/subscription_card.dart';
import 'package:subscription_tracker/ui/subscriptions/widgets/subscription_detail_screen.dart';
import 'package:subscription_tracker/data/services/notification_permission_service.dart';

import '../../fakes/fake_category_repository.dart';
import '../../fakes/fake_notification_service.dart';
import '../../fakes/fake_subscription_repository.dart';
import '../../helpers/test_providers.dart';

final _today = DateTime.utc(2026, 11, 17);

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  group('dengan repository palsu', () {
    late FakeSubscriptionRepository repo;

    setUp(() => repo = FakeSubscriptionRepository());
    tearDown(() => repo.close());

    Future<void> pumpDetail(
      WidgetTester tester, {
      int? id = 1,
      TargetPlatform platform = TargetPlatform.android,
    }) async {
      // Halaman "daftar" palsu di bawah detail, supaya context.pop() punya
      // tujuan.
      final router = GoRouter(
        initialLocation: '/detail',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Text('daftar'),
            routes: [
              GoRoute(
                path: 'detail',
                builder: (_, _) => SubscriptionDetailScreen(id: id),
              ),
            ],
          ),
          // Tujuan tombol Ubah (AppRoutes.subscriptionEdit).
          GoRoute(
            path: '/subscriptions/:id/edit',
            builder: (_, state) =>
                Text('form ubah ${state.pathParameters['id']}'),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        testProviderScope(
          overrides: [
            subscriptionRepositoryProvider.overrideWithValue(repo),
            categoryRepositoryProvider.overrideWithValue(
              FakeCategoryRepository(),
            ),
            todayProvider.overrideWithValue(_today),
          ],
          retry: (_, _) => null,
          child: MaterialApp.router(
            theme: ThemeData(platform: platform),
            routerConfig: router,
          ),
        ),
      );
      // Router membangun layar pada frame berikutnya; tunggu juga ViewModel
      // memuat kategori dan mendengarkan stream.
      await tester.pump();
      await tester.pump();
    }

    Subscription trial({String name = 'Spotify'}) => testSubscription(
      name: name,
      status: SubscriptionStatus.trial,
      trialStartDate: DateTime.utc(2026, 11, 10),
      trialEndDate: DateTime.utc(2026, 11, 19),
      priceAfterTrialIdr: 54990,
    );

    final cancelTrialButton = find.widgetWithText(
      OutlinedButton,
      'Saya sudah membatalkan trial ini',
    );

    Future<void> openCancelTrialDialog(WidgetTester tester) async {
      await tester.tap(cancelTrialButton);
      await tester.pumpAndSettle();
    }

    Future<void> openDeleteDialog(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Hapus'));
      await tester.pumpAndSettle();
    }

    testWidgets('menampilkan nama dan baris detail', (tester) async {
      await pumpDetail(tester);
      repo.emit([testSubscription()]);
      await tester.pump();

      // Tugas 7.1: AppBar berisi teks umum; nama lengkap menjadi judul di
      // isi layar, supaya nama panjang tidak terpotong dan tidak tampil dua
      // kali.
      final inAppBar = find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Detail langganan'),
      );
      expect(inAppBar, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Spotify'),
        ),
        findsNothing,
      );
      expect(find.text('Spotify'), findsOneWidget);
      expect(find.text('Rp54.990 / bulan'), findsOneWidget);
      expect(find.text('Bulanan'), findsOneWidget);
      expect(find.text('3 hari lagi · 20 Nov 2026'), findsOneWidget);
      expect(find.text('3 hari sebelum'), findsOneWidget);
      expect(find.text('Tanpa Kategori'), findsOneWidget);
    });

    testWidgets('id tidak ditemukan: pesan dan tanpa tombol Hapus', (
      tester,
    ) async {
      await pumpDetail(tester, id: 99);
      repo.emit([testSubscription(id: 1)]);
      await tester.pump();

      expect(find.text('Langganan tidak ditemukan'), findsOneWidget);
      expect(find.text('Mungkin sudah dihapus.'), findsOneWidget);
      expect(find.byTooltip('Hapus'), findsNothing);
    });

    testWidgets('id bukan angka: pesan tidak ditemukan', (tester) async {
      await pumpDetail(tester, id: null);

      expect(find.text('Langganan tidak ditemukan'), findsOneWidget);
      expect(repo.watchAllCount, 0);
    });

    testWidgets('error tampil, lalu "Coba lagi" memuat ulang', (tester) async {
      await pumpDetail(tester);
      repo.emitError(StateError('database rusak'));
      await tester.pump();

      expect(find.text('Gagal memuat langganan'), findsOneWidget);

      await tester.tap(find.text('Coba lagi'));
      await tester.pump();
      await tester.pump();
      repo.emit([testSubscription()]);
      await tester.pump();

      expect(find.byType(ErrorView), findsNothing);
      expect(find.text('Spotify'), findsOneWidget);
    });

    // US-05 AC3: Batal tidak menghapus apa pun.
    // US-05 AC1.
    testWidgets('tombol Ubah membuka form ubah langganan ini', (tester) async {
      await pumpDetail(tester);
      repo.emit([testSubscription()]);
      await tester.pump();

      await tester.tap(find.byTooltip('Ubah'));
      await tester.pumpAndSettle();

      expect(find.text('form ubah 1'), findsOneWidget);
    });

    // BR-06: TRIAL bisa diubah sejak tugas 5.1.
    testWidgets('tombol Ubah ada untuk TRIAL, tidak ada bila id tidak '
        'ditemukan', (tester) async {
      await pumpDetail(tester);
      repo.emit([
        testSubscription(
          status: SubscriptionStatus.trial,
          trialStartDate: DateTime.utc(2026, 11, 10),
          trialEndDate: DateTime.utc(2026, 11, 24),
          priceAfterTrialIdr: 54990,
        ),
      ]);
      await tester.pump();
      expect(find.byTooltip('Ubah'), findsOneWidget);
      expect(find.byTooltip('Hapus'), findsOneWidget);

      repo.emit([]);
      await tester.pump();
      expect(find.byTooltip('Ubah'), findsNothing);
    });

    // US-06, tugas 5.2c: tidak aktif hanya bisa dilihat dan dihapus.
    testWidgets('tidak aktif: tanpa tombol Ubah, tombol Hapus tetap ada', (
      tester,
    ) async {
      await pumpDetail(tester);
      for (final status in [
        SubscriptionStatus.paused,
        SubscriptionStatus.cancelled,
        SubscriptionStatus.expired,
      ]) {
        repo.emit([testSubscription(status: status)]);
        await tester.pump();

        expect(find.byTooltip('Ubah'), findsNothing, reason: status.name);
        expect(find.byTooltip('Hapus'), findsOneWidget, reason: status.name);
      }
    });

    testWidgets('dialog Hapus lalu Batal tidak menghapus', (tester) async {
      await pumpDetail(tester);
      repo.emit([testSubscription()]);
      await tester.pump();

      await openDeleteDialog(tester);
      expect(find.text('Hapus langganan?'), findsOneWidget);
      expect(
        find.text('Spotify dan pengingatnya akan dihapus.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(find.text('Hapus langganan?'), findsNothing);
      expect(repo.deletedIds, isEmpty);
      expect(find.byType(SubscriptionDetailScreen), findsOneWidget);
    });

    // US-05 AC2: konfirmasi Hapus menghapus langganan.
    testWidgets('dialog Hapus lalu Hapus menghapus dan menutup detail', (
      tester,
    ) async {
      await pumpDetail(tester);
      repo.emit([testSubscription()]);
      await tester.pump();

      await openDeleteDialog(tester);
      // Tombol di dialog, bukan ikon Hapus di AppBar.
      await tester.tap(find.widgetWithText(TextButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(repo.deletedIds, [1]);
      expect(find.byType(SubscriptionDetailScreen), findsNothing);
      expect(find.text('daftar'), findsOneWidget);
    });

    testWidgets('hapus gagal: SnackBar dan tetap di detail', (tester) async {
      repo.deleteError = StateError('database rusak');
      await pumpDetail(tester);
      repo.emit([testSubscription()]);
      await tester.pump();

      await openDeleteDialog(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Gagal menghapus. Coba lagi.'), findsOneWidget);
      expect(find.text('Spotify'), findsOneWidget);
    });

    // US-12 AC1, BR-12: sisa hari trial di detail.
    testWidgets('TRIAL: label sisa hari dan tanggal berakhir', (tester) async {
      await pumpDetail(tester);
      repo.emit([trial()]);
      await tester.pump();

      expect(find.text('Trial berakhir'), findsOneWidget);
      expect(find.text('2 hari lagi · 19 Nov 2026'), findsOneWidget);
    });

    // BR-06: tombol pembatalan hanya untuk TRIAL.
    testWidgets('tombol batal trial hanya ada untuk TRIAL', (tester) async {
      await pumpDetail(tester);
      repo.emit([trial()]);
      await tester.pump();
      expect(cancelTrialButton, findsOneWidget);

      for (final status in [
        SubscriptionStatus.active,
        SubscriptionStatus.paused,
        SubscriptionStatus.cancelled,
        SubscriptionStatus.expired,
      ]) {
        repo.emit([testSubscription(status: status)]);
        await tester.pump();
        expect(cancelTrialButton, findsNothing, reason: status.name);
      }
    });

    testWidgets('dialog batal trial lalu Batal tidak mengubah apa pun', (
      tester,
    ) async {
      await pumpDetail(tester);
      repo.emit([trial()]);
      await tester.pump();

      await openCancelTrialDialog(tester);
      expect(find.text('Tandai trial sudah dibatalkan?'), findsOneWidget);
      expect(
        find.text(
          'Status Spotify akan menjadi Dibatalkan dan pengingat trial-nya '
          'tidak dikirim lagi.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(find.text('Tandai trial sudah dibatalkan?'), findsNothing);
      expect(repo.updated, isEmpty);
    });

    // BR-06, US-12 AC4; BR-09: statusChangedAt dari todayProvider.
    testWidgets('konfirmasi batal trial: CANCELLED, SnackBar, tetap di '
        'detail', (tester) async {
      await pumpDetail(tester);
      repo.emit([trial()]);
      await tester.pump();

      await openCancelTrialDialog(tester);
      await tester.tap(find.text('Ya, sudah dibatalkan'));
      await tester.pumpAndSettle();

      expect(repo.updated.single.status, SubscriptionStatus.cancelled);
      expect(repo.updated.single.statusChangedAt, _today);
      expect(find.text('Trial ditandai sudah dibatalkan'), findsOneWidget);
      expect(find.byType(SubscriptionDetailScreen), findsOneWidget);
    });

    testWidgets('batal trial gagal: SnackBar dan tombol tetap ada', (
      tester,
    ) async {
      repo.updateError = StateError('database rusak');
      await pumpDetail(tester);
      repo.emit([trial()]);
      await tester.pump();

      await openCancelTrialDialog(tester);
      await tester.tap(find.text('Ya, sudah dibatalkan'));
      await tester.pumpAndSettle();

      expect(find.text('Gagal menyimpan. Coba lagi.'), findsOneWidget);
      expect(
        tester.widget<OutlinedButton>(cancelTrialButton).onPressed,
        isNotNull,
      );
    });

    testWidgets('dialog batal trial bergaya iOS di iPhone', (tester) async {
      await pumpDetail(tester, platform: TargetPlatform.iOS);
      repo.emit([trial()]);
      await tester.pump();

      await openCancelTrialDialog(tester);

      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      expect(
        find.widgetWithText(CupertinoDialogAction, 'Ya, sudah dibatalkan'),
        findsOneWidget,
      );
    });

    testWidgets('dialog bergaya iOS di iPhone', (tester) async {
      await pumpDetail(tester, platform: TargetPlatform.iOS);
      repo.emit([testSubscription()]);
      await tester.pump();

      await openDeleteDialog(tester);

      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      expect(
        find.widgetWithText(CupertinoDialogAction, 'Batal'),
        findsOneWidget,
      );
      final delete = tester.widget<CupertinoDialogAction>(
        find.widgetWithText(CupertinoDialogAction, 'Hapus'),
      );
      expect(delete.isDestructiveAction, isTrue);
    });
  });

  // US-05 AC2 dengan router asli dan database in-memory.
  testWidgets('alur penuh: daftar → detail tanpa NavigationBar → hapus → '
      'kembali ke daftar', (tester) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);
    await tester.runAsync(
      () => LocalSubscriptionRepository(db).add(
        Subscription(
          name: 'Spotify',
          priceIdr: 54990,
          billingPeriod: BillingPeriod.monthly,
          billingDay: 20,
          nextPaymentDate: DateTime.utc(2026, 11, 20),
          status: SubscriptionStatus.active,
          statusChangedAt: _today,
          createdAt: DateTime(2026, 11, 17),
          updatedAt: DateTime(2026, 11, 17),
        ),
      ),
    );
    final notifications = FakeNotificationService();
    await tester.pumpWidget(
      testProviderScope(
        notifications: notifications,
        // Izin lewat NotificationPermissionService asli (BR-07).
        permission: NotificationPermissionService(notifications),
        database: db,
        overrides: [todayProvider.overrideWithValue(_today)],
        child: const SubscriptionTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Langganan'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SubscriptionCard));
    await tester.pumpAndSettle();

    expect(find.byType(SubscriptionDetailScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(find.byType(SubscriptionDetailScreen), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(SubscriptionCard), findsNothing);
    expect(find.text('Belum ada langganan aktif'), findsOneWidget);
    final rows = await tester.runAsync(() => db.select(db.subscriptions).get());
    expect(rows, isEmpty);
  });

  // BR-06, US-12 AC4 dengan router asli dan database in-memory.
  testWidgets('alur penuh: dashboard → detail trial → batalkan → status '
      'Dibatalkan dan trial hilang dari dashboard', (tester) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);
    final repository = LocalSubscriptionRepository(db);
    final saved = await tester.runAsync(
      () => repository.add(
        Subscription(
          name: 'Netflix',
          priceIdr: 54000,
          billingPeriod: BillingPeriod.monthly,
          billingDay: 24,
          nextPaymentDate: DateTime.utc(2026, 11, 24),
          status: SubscriptionStatus.trial,
          statusChangedAt: DateTime.utc(2026, 11, 10),
          trialStartDate: DateTime.utc(2026, 11, 10),
          trialEndDate: DateTime.utc(2026, 11, 24),
          priceAfterTrialIdr: 54000,
          createdAt: DateTime(2026, 11, 10),
          updatedAt: DateTime(2026, 11, 10),
        ),
      ),
    );
    final notifications = FakeNotificationService();
    await tester.pumpWidget(
      testProviderScope(
        notifications: notifications,
        // Izin lewat NotificationPermissionService asli (BR-07).
        permission: NotificationPermissionService(notifications),
        database: db,
        overrides: [todayProvider.overrideWithValue(_today)],
        child: const SubscriptionTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(NearestTrialCard));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saya sudah membatalkan trial ini'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, sudah dibatalkan'));
    await tester.pumpAndSettle();

    expect(find.byType(SubscriptionDetailScreen), findsOneWidget);
    expect(find.text('Dibatalkan'), findsOneWidget);
    expect(find.text('Trial berakhir'), findsNothing);
    expect(find.text('Saya sudah membatalkan trial ini'), findsNothing);
    // Tugas 5.2c: setelah dibatalkan, langganan tidak bisa diubah lagi.
    expect(find.byTooltip('Ubah'), findsNothing);
    expect(find.byTooltip('Hapus'), findsOneWidget);

    // Bukan pageBack(): tooltip tombol kembali berbahasa Indonesia.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.byType(NearestTrialCard), findsNothing);
    expect(find.text('Tidak ada free trial yang berjalan.'), findsOneWidget);
    final stored = await tester.runAsync(
      () => repository.getById(saved?.id ?? -1),
    );
    expect(stored?.status, SubscriptionStatus.cancelled);
    expect(stored?.statusChangedAt, _today);
  });
}
