import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/routing/app_router.dart';
import 'package:subscription_tracker/ui/core/widgets/state_views.dart';
import 'package:subscription_tracker/ui/dashboard/widgets/dashboard_screen.dart';

import '../../fakes/fake_subscription_repository.dart';

void main() {
  late FakeSubscriptionRepository repo;

  setUp(() => repo = FakeSubscriptionRepository());
  tearDown(() => repo.close());

  Future<void> pumpScreen(
    WidgetTester tester, {
    Widget? app,
  }) => tester.pumpWidget(
    ProviderScope(
      overrides: [subscriptionRepositoryProvider.overrideWithValue(repo)],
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

    expect(find.text('Rp200.000'), findsOneWidget);
    expect(find.text('Rp2.400.000'), findsOneWidget);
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

    expect(find.text('Rp0'), findsNWidgets(2));
    expect(find.text('Belum ada langganan'), findsNothing);
  });

  // US-07 AC4.
  testWidgets('belum ada langganan: Rp0 dan ajakan menambah', (tester) async {
    await pumpScreen(tester);
    repo.emit([]);
    await tester.pump();

    expect(find.text('Rp0'), findsNWidgets(2));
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
}
