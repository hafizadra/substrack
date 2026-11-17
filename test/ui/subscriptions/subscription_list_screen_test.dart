import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/routing/app_router.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';
import 'package:subscription_tracker/ui/core/widgets/state_views.dart';
import 'package:subscription_tracker/ui/subscriptions/widgets/subscription_card.dart';
import 'package:subscription_tracker/ui/subscriptions/widgets/subscription_list_screen.dart';

import '../../fakes/fake_subscription_repository.dart';

void main() {
  late FakeSubscriptionRepository repo;

  setUpAll(() => initializeDateFormatting('id_ID'));

  setUp(() => repo = FakeSubscriptionRepository());
  tearDown(() => repo.close());

  Future<void> pumpScreen(WidgetTester tester) => tester.pumpWidget(
    ProviderScope(
      overrides: [
        subscriptionRepositoryProvider.overrideWithValue(repo),
        todayProvider.overrideWithValue(DateTime.utc(2026, 11, 17)),
      ],
      // Matikan retry otomatis Riverpod agar error tidak meninggalkan timer.
      retry: (_, _) => null,
      child: const MaterialApp(home: SubscriptionListScreen()),
    ),
  );

  // Indikator loading berputar terus, jadi test memakai pump(), bukan
  // pumpAndSettle(), selama loading masih tampil.

  testWidgets('loading adaptif tampil sebelum data pertama', (tester) async {
    await pumpScreen(tester);

    expect(find.byType(LoadingView), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('empty state bila belum ada langganan', (tester) async {
    await pumpScreen(tester);
    repo.emit([]);
    await tester.pump();

    expect(find.byType(EmptyView), findsOneWidget);
    expect(find.text('Belum ada langganan'), findsOneWidget);
    expect(find.byType(SubscriptionCard), findsNothing);
  });

  // BR-12: nama, harga rupiah, siklus, sisa hari.
  testWidgets('kartu menampilkan nama, harga, siklus, dan sisa hari', (
    tester,
  ) async {
    await pumpScreen(tester);
    repo.emit([testSubscription()]);
    await tester.pump();

    expect(find.byType(SubscriptionCard), findsOneWidget);
    expect(find.text('Spotify'), findsOneWidget);
    expect(find.text('Rp54.990 / bulan'), findsOneWidget);
    expect(find.text('3 hari lagi · 20 Nov 2026'), findsOneWidget);
  });

  // BR-06: label "Trial" dari status TRIAL; BR-02: status tidak aktif
  // tanpa hitungan hari.
  testWidgets('label status untuk TRIAL, PAUSED, dan CANCELLED', (
    tester,
  ) async {
    await pumpScreen(tester);
    repo.emit([
      testSubscription(
        id: 1,
        name: 'Canva Pro',
        status: SubscriptionStatus.trial,
        trialStartDate: DateTime.utc(2026, 11, 1),
        trialEndDate: DateTime.utc(2026, 11, 19),
        priceAfterTrialIdr: 54990,
      ),
      testSubscription(
        id: 2,
        name: 'Netflix',
        status: SubscriptionStatus.paused,
      ),
      testSubscription(
        id: 3,
        name: 'Disney+',
        status: SubscriptionStatus.cancelled,
      ),
    ]);
    await tester.pump();

    expect(find.text('Trial'), findsOneWidget);
    expect(
      find.text('2 hari lagi · trial berakhir 19 Nov 2026'),
      findsOneWidget,
    );
    expect(find.text('Dijeda'), findsOneWidget);
    expect(find.text('Dibatalkan'), findsOneWidget);
    // Hanya kartu trial yang punya hitungan hari.
    expect(find.textContaining('hari lagi'), findsOneWidget);
  });

  testWidgets('daftar berubah otomatis saat data berubah', (tester) async {
    await pumpScreen(tester);
    repo.emit([testSubscription(name: 'Spotify')]);
    await tester.pump();
    expect(find.byType(SubscriptionCard), findsOneWidget);

    repo.emit([
      testSubscription(id: 1, name: 'Spotify'),
      testSubscription(id: 2, name: 'Netflix'),
    ]);
    await tester.pump();

    expect(find.byType(SubscriptionCard), findsNWidgets(2));
    expect(find.text('Netflix'), findsOneWidget);
  });

  testWidgets('error tampil, lalu "Coba lagi" memuat ulang', (tester) async {
    await pumpScreen(tester);
    repo.emitError(StateError('database rusak'));
    await tester.pump();

    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.text('Gagal memuat langganan'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pump();
    repo.emit([testSubscription()]);
    await tester.pump();

    expect(repo.watchAllCount, 2);
    expect(find.byType(ErrorView), findsNothing);
    expect(find.byType(SubscriptionCard), findsOneWidget);
  });

  testWidgets('tombol tambah membuka form tambah', (tester) async {
    final router = GoRouter(
      initialLocation: AppRoutes.subscriptions,
      routes: [
        GoRoute(
          path: AppRoutes.subscriptions,
          builder: (_, _) => const SubscriptionListScreen(),
          routes: [
            GoRoute(path: 'new', builder: (_, _) => const Text('form tambah')),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subscriptionRepositoryProvider.overrideWithValue(repo),
          todayProvider.overrideWithValue(DateTime.utc(2026, 11, 17)),
        ],
        retry: (_, _) => null,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    // Router membangun layar pada frame berikutnya; tunggu sampai daftar
    // mendengarkan stream sebelum mengirim data.
    await tester.pump();
    repo.emit([]);
    await tester.pump();

    await tester.tap(find.byTooltip('Tambah langganan'));
    await tester.pumpAndSettle();

    expect(find.text('form tambah'), findsOneWidget);
  });

  testWidgets('mengetuk kartu membuka detail langganan itu', (tester) async {
    final router = GoRouter(
      initialLocation: AppRoutes.subscriptions,
      routes: [
        GoRoute(
          path: AppRoutes.subscriptions,
          builder: (_, _) => const SubscriptionListScreen(),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, state) =>
                  Text('detail ${state.pathParameters['id']}'),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subscriptionRepositoryProvider.overrideWithValue(repo),
          todayProvider.overrideWithValue(DateTime.utc(2026, 11, 17)),
        ],
        retry: (_, _) => null,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();
    repo.emit([
      testSubscription(id: 1, name: 'Spotify'),
      testSubscription(id: 7, name: 'Netflix'),
    ]);
    await tester.pump();

    await tester.tap(find.text('Netflix'));
    await tester.pumpAndSettle();

    expect(find.text('detail 7'), findsOneWidget);
  });
}
