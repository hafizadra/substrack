import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/services/notification_permission_service.dart';
import 'package:subscription_tracker/data/services/settings_service.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/routing/app_router.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';
import 'package:subscription_tracker/ui/core/widgets/state_views.dart';
import 'package:subscription_tracker/ui/dashboard/widgets/dashboard_screen.dart';
import 'package:subscription_tracker/ui/dashboard/widgets/reminder_permission_banner.dart';
import 'package:subscription_tracker/ui/subscriptions/widgets/subscription_form_screen.dart';

import '../../fakes/fake_category_repository.dart';
import '../../fakes/fake_notification_permission_service.dart';
import '../../fakes/fake_notification_service.dart';
import '../../fakes/fake_settings_service.dart';
import '../../fakes/fake_subscription_repository.dart';
import '../../helpers/test_providers.dart';

void main() {
  late FakeSubscriptionRepository repo;
  late FakeNotificationService notifications;
  late FakeNotificationPermissionService permission;

  setUpAll(() => initializeDateFormatting('id_ID'));

  setUp(() {
    repo = FakeSubscriptionRepository();
    // Bawaan: izin aktif, jadi banner izin tidak tampil.
    notifications = FakeNotificationService();
    permission = FakeNotificationPermissionService(
      result: PermissionRequestResult.previouslyDenied,
    );
  });
  tearDown(() => repo.close());

  Future<void> pumpScreen(
    WidgetTester tester, {
    Widget? app,
    Map<String, Object> sharedPreferences = const {},
    SettingsService? settings,
  }) => tester.pumpWidget(
    testProviderScope(
      notifications: notifications,
      permission: permission,
      sharedPreferences: sharedPreferences,
      overrides: [
        subscriptionRepositoryProvider.overrideWithValue(repo),
        categoryRepositoryProvider.overrideWithValue(FakeCategoryRepository()),
        todayProvider.overrideWithValue(DateTime.utc(2026, 11, 17)),
        if (settings != null)
          settingsServiceProvider.overrideWithValue(settings),
      ],
      // Matikan retry otomatis Riverpod agar error tidak meninggalkan timer.
      retry: (_, _) => null,
      child: app ?? const MaterialApp(home: DashboardScreen()),
    ),
  );

  // Indikator loading berputar terus, jadi test memakai pump(), bukan
  // pumpAndSettle(), selama loading masih tampil.

  testWidgets('loading adaptif tampil sebelum data pertama', (tester) async {
    await pumpScreen(tester);

    expect(find.byType(LoadingView), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  // BR-01, TC-08.
  testWidgets('TC-08: Rp200.000 per bulan dan Rp2.400.000 per tahun', (
    tester,
  ) async {
    await pumpScreen(tester);
    repo.emit([
      testSubscription(id: 1, priceIdr: 100000),
      testSubscription(
        id: 2,
        priceIdr: 1200000,
        billingPeriod: BillingPeriod.yearly,
      ),
    ]);
    await tester.pump();

    expect(find.text('Rata-rata per bulan'), findsOneWidget);
    expect(find.text('Rp200.000'), findsOneWidget);
    expect(find.text('setara Rp2.400.000 per tahun'), findsOneWidget);
    expect(find.text('Dari langganan yang aktif saat ini'), findsOneWidget);
    expect(find.text('Belum ada langganan'), findsNothing);
  });

  // US-07 AC3.
  testWidgets('total diperbarui saat data berubah', (tester) async {
    await pumpScreen(tester);
    repo.emit([testSubscription(id: 1, priceIdr: 100000)]);
    await tester.pump();
    expect(find.text('Rp100.000'), findsOneWidget);

    repo.emit([
      testSubscription(id: 1, priceIdr: 100000),
      testSubscription(id: 2, priceIdr: 50000),
    ]);
    await tester.pump();
    expect(find.text('Rp150.000'), findsOneWidget);
    expect(find.text('Rp100.000'), findsNothing);
  });

  // US-07 AC4, BR-02.
  testWidgets('tanpa ACTIVE: Rp0 tanpa ajakan menambah', (tester) async {
    await pumpScreen(tester);
    repo.emit([testSubscription(status: SubscriptionStatus.paused)]);
    await tester.pump();

    expect(find.text('Rp0'), findsOneWidget);
    expect(find.text('setara Rp0 per tahun'), findsOneWidget);
    expect(find.text('Belum ada langganan'), findsNothing);
  });

  // US-07 AC4.
  testWidgets('belum ada langganan: Rp0 dan ajakan menambah', (tester) async {
    await pumpScreen(tester);
    repo.emit([]);
    await tester.pump();

    expect(find.text('Rp0'), findsOneWidget);
    expect(find.text('setara Rp0 per tahun'), findsOneWidget);
    expect(find.text('Belum ada langganan'), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, 'Tambah langganan'),
      findsOneWidget,
    );
  });

  testWidgets('tombol Tambah langganan membuka form tambah', (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const DashboardScreen()),
        GoRoute(
          path: AppRoutes.subscriptionNew,
          builder: (_, _) => const Text('Form tambah'),
        ),
      ],
    );
    addTearDown(router.dispose);

    await pumpScreen(tester, app: MaterialApp.router(routerConfig: router));
    repo.emit([]);
    await tester.pump();

    await tester.tap(find.text('Tambah langganan'));
    await tester.pumpAndSettle();

    expect(find.text('Form tambah'), findsOneWidget);
  });

  testWidgets('ringkasan: jumlah aktif dan trial terdekat', (tester) async {
    await pumpScreen(tester);
    repo.emit([
      testSubscription(id: 1),
      testSubscription(id: 2),
      testSubscription(
        id: 3,
        name: 'Netflix',
        status: SubscriptionStatus.trial,
        trialEndDate: DateTime.utc(2026, 11, 20),
        priceAfterTrialIdr: 54990,
      ),
    ]);
    await tester.pump();

    expect(find.widgetWithText(ListTile, 'Langganan aktif'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Netflix'), findsOneWidget);
    expect(
      find.text('3 hari lagi · berakhir 20 Nov 2026\nLalu Rp54.990 / bulan'),
      findsOneWidget,
    );
  });

  testWidgets('tanpa trial: pesan tidak ada free trial', (tester) async {
    await pumpScreen(tester);
    repo.emit([testSubscription()]);
    await tester.pump();

    expect(find.text('Tidak ada free trial yang berjalan.'), findsOneWidget);
  });

  testWidgets('TRIAL tanpa trialEndDate tidak membuat dashboard error', (
    tester,
  ) async {
    await pumpScreen(tester);
    repo.emit([
      testSubscription(id: 1, priceIdr: 100000),
      testSubscription(id: 2, name: 'Rusak', status: SubscriptionStatus.trial),
    ]);
    await tester.pump();

    expect(find.byType(ErrorView), findsNothing);
    expect(find.text('Rp100.000'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Tidak ada free trial yang berjalan.'), findsOneWidget);
    expect(find.text('Rusak'), findsNothing);
  });

  testWidgets('ketuk trial terdekat membuka detail', (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const DashboardScreen()),
        GoRoute(
          path: '/subscriptions/:id',
          builder: (_, state) => Text('Detail ${state.pathParameters['id']}'),
        ),
      ],
    );
    addTearDown(router.dispose);

    await pumpScreen(tester, app: MaterialApp.router(routerConfig: router));
    repo.emit([
      testSubscription(
        id: 9,
        name: 'Netflix',
        status: SubscriptionStatus.trial,
        trialEndDate: DateTime.utc(2026, 11, 20),
        priceAfterTrialIdr: 54990,
      ),
    ]);
    await tester.pump();

    await tester.tap(find.text('Netflix'));
    await tester.pumpAndSettle();

    expect(find.text('Detail 9'), findsOneWidget);
  });

  testWidgets('error tampil, lalu "Coba lagi" memuat ulang', (tester) async {
    await pumpScreen(tester);
    repo.emitError(StateError('database rusak'));
    await tester.pump();

    expect(find.text('Gagal memuat ringkasan'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pump();
    repo.emit([testSubscription(priceIdr: 100000)]);
    await tester.pump();

    expect(repo.watchAllCount, 2);
    expect(find.byType(ErrorView), findsNothing);
    expect(find.text('Rp100.000'), findsOneWidget);
  });

  group('banner izin notifikasi (US-04 AC5)', () {
    final trial = testSubscription(
      id: 7,
      status: SubscriptionStatus.trial,
      trialStartDate: DateTime.utc(2026, 11, 10),
      trialEndDate: DateTime.utc(2026, 11, 24),
      priceAfterTrialIdr: 54990,
    );

    /// Menampilkan dashboard dengan izin ditolak dan data [subscriptions].
    Future<void> pumpDenied(
      WidgetTester tester,
      List<Subscription> subscriptions,
    ) async {
      notifications.permissionGranted = false;
      await pumpScreen(tester);
      // Status izin terbaca dulu, supaya ViewModel banner sudah mendengarkan
      // repository sebelum data dikirim.
      await tester.pump();
      repo.emit(subscriptions);
      await tester.pump();
    }

    testWidgets('izin ditolak dan ada trial → banner tampil', (tester) async {
      await pumpDenied(tester, [trial]);

      expect(find.byType(ReminderPermissionBanner), findsOneWidget);
      expect(find.text('Pengingat tidak aktif'), findsOneWidget);
      expect(
        find.widgetWithText(TextButton, 'Buka pengaturan'),
        findsOneWidget,
      );
      // Petunjuk umum, karena iOS bisa membuka halaman utama Settings (6.6).
      expect(
        find.text(
          'Bila halaman notifikasi tidak langsung terbuka, cari '
          'SubsTrack di pengaturan notifikasi HP.',
        ),
        findsOneWidget,
      );
      // Tidak ada tombol tutup.
      expect(find.byIcon(Icons.close), findsNothing);
    });

    testWidgets('izin aktif → banner tidak tampil', (tester) async {
      await pumpScreen(tester);
      await tester.pump();
      repo.emit([trial]);
      await tester.pump();

      expect(find.text('Rp0'), findsOneWidget);
      expect(find.byType(ReminderPermissionBanner), findsNothing);
    });

    testWidgets('izin ditolak tanpa pengingat → banner tidak tampil', (
      tester,
    ) async {
      await pumpDenied(tester, [
        testSubscription(status: SubscriptionStatus.paused),
      ]);

      expect(find.byType(ReminderPermissionBanner), findsNothing);
    });

    testWidgets('tombol membuka pengaturan bila dialog sudah dijawab', (
      tester,
    ) async {
      await pumpDenied(tester, [trial]);

      await tester.tap(find.text('Buka pengaturan'));
      await tester.pump();

      expect(permission.requests, 1);
      expect(notifications.openSettingsCalls, 1);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('pengaturan tidak bisa dibuka → snackbar petunjuk', (
      tester,
    ) async {
      notifications.openSettingsResult = false;
      await pumpDenied(tester, [trial]);

      await tester.tap(find.text('Buka pengaturan'));
      await tester.pump();

      expect(
        find.text(
          'Pengaturan tidak bisa dibuka. Cari SubsTrack di '
          'pengaturan notifikasi HP.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('dialog baru saja ditolak → tanpa pengaturan dan snackbar', (
      tester,
    ) async {
      permission.result = PermissionRequestResult.denied;
      await pumpDenied(tester, [trial]);

      await tester.tap(find.text('Buka pengaturan'));
      await tester.pump();

      expect(notifications.openSettingsCalls, 0);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(ReminderPermissionBanner), findsOneWidget);
    });
  });

  group('petunjuk langganan pertama (tugas 7.5b)', () {
    const hint = 'Mulai dari sini: catat langganan pertamamu.';
    const key = SettingsService.hasSavedSubscriptionKey;

    /// Dashboard dengan rute form tambah asli, supaya penanda diisi lewat
    /// alur simpan yang sebenarnya.
    Future<void> pumpWithForm(WidgetTester tester) async {
      // Layar tinggi supaya tombol Simpan terlihat tanpa scroll.
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const DashboardScreen()),
          GoRoute(
            path: AppRoutes.subscriptionNew,
            builder: (_, _) => const SubscriptionFormScreen(),
          ),
        ],
      );
      addTearDown(router.dispose);
      await pumpScreen(tester, app: MaterialApp.router(routerConfig: router));
    }

    /// Dari Dashboard kosong: Tambah langganan → isi form → Simpan.
    Future<void> saveFirstSubscription(WidgetTester tester) async {
      await tester.tap(find.text('Tambah langganan'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama langganan'),
        'Spotify',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Biaya per siklus'),
        '54990',
      );
      await tester.tap(find.widgetWithText(ActionChip, '7 hari lagi'));
      await tester.pump();
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
    }

    /// Mengirim [subscriptions] lalu menunggu layar selesai berubah.
    /// `pumpAndSettle`, bukan satu `pump`: ViewModel membaca penanda secara
    /// asinkron (`asyncMap`), jadi ringkasan baru bisa tiba satu frame
    /// kemudian. Aman karena tidak ada indikator loading setelah data tiba.
    Future<void> emit(
      WidgetTester tester,
      List<Subscription> subscriptions,
    ) async {
      repo.emit(subscriptions);
      await tester.pumpAndSettle();
    }

    Future<bool?> storedFlag() async =>
        (await SharedPreferences.getInstance()).getBool(key);

    testWidgets('belum pernah menyimpan → petunjuk di atas tombol', (
      tester,
    ) async {
      await pumpScreen(tester);
      await emit(tester, []);

      expect(find.text(hint), findsOneWidget);
      final button = find.widgetWithText(FilledButton, 'Tambah langganan');
      expect(
        tester.getBottomLeft(find.text(hint)).dy,
        lessThanOrEqualTo(tester.getTopLeft(button).dy),
      );
      // Teks EmptyView kembali ke teks lama, tidak dobel dengan petunjuk.
      expect(
        find.text('Tambahkan langganan untuk melihat total pengeluaranmu.'),
        findsOneWidget,
      );
    });

    testWidgets('hilang setelah langganan pertama tersimpan', (tester) async {
      await pumpWithForm(tester);
      await emit(tester, []);
      expect(find.text(hint), findsOneWidget);

      await saveFirstSubscription(tester);

      expect(find.byType(SubscriptionFormScreen), findsNothing);
      expect(await storedFlag(), isTrue);
      await emit(tester, repo.added);
      expect(find.text(hint), findsNothing);
      expect(find.text('Langganan aktif'), findsOneWidget);
    });

    testWidgets('tetap hilang setelah semua langganan dihapus', (tester) async {
      await pumpWithForm(tester);
      await emit(tester, []);
      await saveFirstSubscription(tester);
      await emit(tester, repo.added);

      // Langganan satu-satunya dihapus.
      await emit(tester, []);

      expect(find.text('Belum ada langganan'), findsOneWidget);
      expect(find.text(hint), findsNothing);
    });

    testWidgets('penanda sudah ada sejak awal → petunjuk tidak tampil', (
      tester,
    ) async {
      await pumpScreen(tester, sharedPreferences: {key: true});
      await emit(tester, []);

      expect(find.text('Belum ada langganan'), findsOneWidget);
      expect(find.text(hint), findsNothing);
    });

    testWidgets('penanda gagal dibaca → ringkasan tampil tanpa petunjuk', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        settings: FakeSettingsService()
          ..hasSavedReadError = StateError('prefs rusak'),
      );
      await emit(tester, []);

      expect(find.byType(ErrorView), findsNothing);
      expect(find.text('Rp0'), findsOneWidget);
      expect(find.text('Belum ada langganan'), findsOneWidget);
      expect(find.text(hint), findsNothing);
    });
  });
}
