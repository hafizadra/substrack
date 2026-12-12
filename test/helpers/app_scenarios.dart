import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/app.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/routing/app_router.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';
import 'package:subscription_tracker/ui/premium/widgets/premium_demo_dialog.dart';

import '../fakes/fake_category_repository.dart';
import '../fakes/fake_notification_service.dart';
import '../fakes/fake_subscription_repository.dart';
import 'test_providers.dart';

// Kondisi layar untuk test seluruh aplikasi (tugas 7.1): aplikasi asli dengan
// router asli, data dari repository palsu. Dipakai test aksesibilitas dan
// test ukuran huruf.

final _today = DateTime.utc(2026, 11, 17);

/// Data contoh: nama panjang, trial, dan dua langganan tidak aktif.
final scenarioSubscriptions = [
  testSubscription(
    id: 1,
    name: 'Netflix Premium Keluarga Ultra HD 4K',
    priceIdr: 186000,
  ),
  testSubscription(
    id: 2,
    name: 'Spotify',
    status: SubscriptionStatus.trial,
    trialStartDate: DateTime.utc(2026, 11, 10),
    trialEndDate: DateTime.utc(2026, 11, 24),
    priceAfterTrialIdr: 54990,
  ),
  testSubscription(
    id: 3,
    name: 'YouTube Premium',
    status: SubscriptionStatus.paused,
    billingPeriod: BillingPeriod.yearly,
    priceIdr: 1200000,
  ),
  testSubscription(
    id: 4,
    name: 'Disney+ Hotstar',
    status: SubscriptionStatus.cancelled,
  ),
];

/// Satu kondisi layar: buka [location] dengan isi repository [data]
/// (`null` = repository error), lalu jalankan [action] bila ada.
typedef AppScenario = ({
  String name,
  String location,
  List<Subscription>? data,
  Future<void> Function(WidgetTester tester)? action,
  bool isDialog,
});

AppScenario _scenario(
  String name,
  String location, {
  List<Subscription>? data,
  bool error = false,
  Future<void> Function(WidgetTester tester)? action,
  bool isDialog = false,
}) => (
  name: name,
  location: location,
  data: error ? null : (data ?? scenarioSubscriptions),
  action: action,
  isDialog: isDialog,
);

/// Semua layar, termasuk kondisi kosong, error, dan dialog.
final appScenarios = <AppScenario>[
  // Izin notifikasi mati di [pumpScenario], jadi banner izin ikut tampil.
  _scenario('Dashboard dengan data dan banner izin', AppRoutes.dashboard),
  // Tugas 7.5b: shared_preferences palsu kosong, jadi petunjuk langganan
  // pertama ikut tampil dan ikut diperiksa kontras serta ukuran hurufnya.
  _scenario(
    'Dashboard kosong',
    AppRoutes.dashboard,
    data: const [],
    action: (tester) async => expect(
      find.text('Mulai dari sini: catat langganan pertamamu.'),
      findsOneWidget,
    ),
  ),
  _scenario('Dashboard error', AppRoutes.dashboard, error: true),
  _scenario('Langganan tab Aktif', AppRoutes.subscriptions),
  _scenario(
    'Langganan tab Tidak aktif',
    AppRoutes.subscriptions,
    action: (tester) => tester.tap(find.text('Tidak aktif')),
  ),
  _scenario('Langganan kosong', AppRoutes.subscriptions, data: const []),
  _scenario('Detail aktif', AppRoutes.subscriptionDetail(1)),
  _scenario('Detail trial', AppRoutes.subscriptionDetail(2)),
  _scenario('Form tambah', AppRoutes.subscriptionNew),
  _scenario(
    'Form tambah trial',
    AppRoutes.subscriptionNew,
    action: (tester) => tester.tap(find.text('Free trial')),
  ),
  // Tugas 7.5: chip "30 hari lagi" tersembunyi di siklus mingguan.
  _scenario(
    'Form tambah mingguan',
    AppRoutes.subscriptionNew,
    action: (tester) async {
      await tester.tap(find.text('Bulanan'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Mingguan').last);
    },
  ),
  _scenario('Form ubah', AppRoutes.subscriptionEdit(1)),
  // Tugas 7.5 R1: baris status trial tanpa sakelar, dan chip trial berakhir.
  _scenario('Form ubah trial', AppRoutes.subscriptionEdit(2)),
  _scenario('Pengaturan', AppRoutes.settings),
  // Tugas P.2: halaman Upgrade dan dialog demonya.
  _scenario('Premium', AppRoutes.premium),
  _scenario(
    'Dialog Premium demo',
    AppRoutes.premium,
    action: (tester) async {
      final upgrade = find.text('Upgrade').hitTestable();
      await tester.scrollUntilVisible(upgrade, 100);
      await tester.tap(upgrade);
      // Pastikan dialognya benar-benar terbuka, supaya pemeriksaan
      // aksesibilitas dan ukuran huruf tidak diam-diam memeriksa halaman.
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text(PremiumDemoDialog.title), findsOneWidget);
    },
    isDialog: true,
  ),
  _scenario(
    'Dialog hapus',
    AppRoutes.subscriptionDetail(1),
    action: (tester) => tester.tap(find.byTooltip('Hapus')),
    isDialog: true,
  ),
  _scenario(
    'Dialog batalkan trial',
    AppRoutes.subscriptionDetail(2),
    action: (tester) =>
        tester.tap(find.text('Saya sudah membatalkan trial ini')),
    isDialog: true,
  ),
];

/// Menjalankan aplikasi pada layar [scenario]. Ukuran layar, kecerahan, dan
/// ukuran huruf diatur pemanggil lewat `tester.view` dan
/// `tester.platformDispatcher`.
Future<void> pumpScenario(WidgetTester tester, AppScenario scenario) async {
  final data = scenario.data;
  final repo = FakeSubscriptionRepository()..stored.addAll(data ?? const []);
  // Tidak ditunggu: bila test gagal, stream bisa masih punya pendengar dan
  // close() tidak pernah selesai, sehingga test menggantung, bukan gagal.
  addTearDown(() => unawaited(repo.close()));

  await tester.pumpWidget(
    testProviderScope(
      notifications: FakeNotificationService(permissionGranted: false),
      overrides: [
        subscriptionRepositoryProvider.overrideWithValue(repo),
        categoryRepositoryProvider.overrideWithValue(FakeCategoryRepository()),
        todayProvider.overrideWithValue(_today),
      ],
      // Matikan retry otomatis Riverpod agar error tidak meninggalkan timer.
      retry: (_, _) => null,
      child: const SubscriptionTrackerApp(),
    ),
  );
  ProviderScope.containerOf(tester.element(find.byType(MaterialApp)))
      .read(appRouterProvider)
      .go(scenario.location);

  // Repository palsu memakai broadcast stream tanpa nilai terakhir, jadi data
  // dikirim ulang beberapa kali supaya ViewModel yang baru mendengarkan
  // (setelah pindah layar atau ganti tab) ikut menerimanya. pump() dengan
  // durasi, bukan pumpAndSettle(): indikator loading berputar terus.
  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      if (data == null) {
        repo.emitError(StateError('database rusak'));
      } else {
        repo.emit(data);
      }
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  await settle();
  if (scenario.action case final action?) {
    await action(tester);
    await settle();
  }
}

/// Ukuran layar iPhone 15 (393 × 852 dp). [widthDp] 360 = HP Android kecil.
void setPhoneSize(
  WidgetTester tester, {
  double widthDp = 393,
  double heightDp = 852,
}) {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = Size(widthDp * 3, heightDp * 3);
  addTearDown(tester.view.reset);
}
