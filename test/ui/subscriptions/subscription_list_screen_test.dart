import 'package:flutter/cupertino.dart';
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
import 'package:subscription_tracker/ui/subscriptions/view_models/subscription_list_view_model.dart';
import 'package:subscription_tracker/ui/subscriptions/widgets/subscription_card.dart';
import 'package:subscription_tracker/ui/subscriptions/widgets/subscription_list_screen.dart';

import '../../fakes/fake_subscription_repository.dart';

void main() {
  late FakeSubscriptionRepository repo;

  setUpAll(() => initializeDateFormatting('id_ID'));

  setUp(() => repo = FakeSubscriptionRepository());
  tearDown(() => repo.close());

  Future<void> pumpScreen(
    WidgetTester tester, {
    TargetPlatform platform = TargetPlatform.android,
  }) => tester.pumpWidget(
    ProviderScope(
      overrides: [
        subscriptionRepositoryProvider.overrideWithValue(repo),
        todayProvider.overrideWithValue(DateTime.utc(2026, 11, 17)),
      ],
      // Matikan retry otomatis Riverpod agar error tidak meninggalkan timer.
      retry: (_, _) => null,
      child: MaterialApp(
        theme: ThemeData(platform: platform),
        home: const SubscriptionListScreen(),
      ),
    ),
  );

  Future<void> showInactive(WidgetTester tester) async {
    await tester.tap(find.text('Tidak aktif'));
    await tester.pump();
  }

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
    expect(find.text('Belum ada langganan aktif'), findsOneWidget);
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
  // tanpa hitungan hari. PAUSED dan CANCELLED ada di "Tidak aktif" (5.2b).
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

    await showInactive(tester);

    expect(find.text('Dijeda'), findsOneWidget);
    expect(find.text('Dibatalkan'), findsOneWidget);
    // Kartu tidak aktif tidak punya hitungan hari.
    expect(find.textContaining('hari lagi'), findsNothing);
  });

  group('pilihan Aktif | Tidak aktif (US-06 AC2)', () {
    final mixed = [
      testSubscription(id: 1, name: 'Spotify'),
      testSubscription(
        id: 2,
        name: 'Netflix',
        status: SubscriptionStatus.paused,
      ).copyWith(statusChangedAt: DateTime.utc(2026, 11, 5)),
      testSubscription(
        id: 3,
        name: 'Disney+',
        status: SubscriptionStatus.cancelled,
      ).copyWith(statusChangedAt: DateTime.utc(2026, 11, 12)),
    ];

    testWidgets('bawaan Aktif: hanya ACTIVE dan TRIAL', (tester) async {
      await pumpScreen(tester);
      repo.emit(mixed);
      await tester.pump();

      final button = tester.widget<SegmentedButton<SubscriptionListFilter>>(
        find.byType(SegmentedButton<SubscriptionListFilter>),
      );
      expect(button.selected, {SubscriptionListFilter.active});
      expect(find.text('Spotify'), findsOneWidget);
      expect(find.text('Netflix'), findsNothing);
      expect(find.text('Disney+'), findsNothing);
    });

    // BR-09, BR-12: tanggal perubahan status, terbaru di atas.
    testWidgets('Tidak aktif: kartu dengan tanggal perubahan status', (
      tester,
    ) async {
      await pumpScreen(tester);
      repo.emit(mixed);
      await tester.pump();

      await showInactive(tester);

      expect(find.text('Spotify'), findsNothing);
      expect(find.byType(SubscriptionCard), findsNWidgets(2));
      expect(find.text('Sejak 12 Nov 2026'), findsOneWidget);
      expect(find.text('Sejak 5 Nov 2026'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Disney+')).dy,
        lessThan(tester.getTopLeft(find.text('Netflix')).dy),
      );

      await tester.tap(find.text('Aktif'));
      await tester.pump();
      expect(find.text('Spotify'), findsOneWidget);
      expect(find.text('Netflix'), findsNothing);
    });

    testWidgets('tampilan kosong Aktif dan Tidak aktif berbeda', (
      tester,
    ) async {
      await pumpScreen(tester);
      repo.emit([mixed[1]]);
      await tester.pump();

      expect(find.text('Belum ada langganan aktif'), findsOneWidget);
      expect(find.text('Ketuk + untuk menambahkan langganan.'), findsOneWidget);

      repo.emit([mixed[0]]);
      await tester.pump();
      await showInactive(tester);

      expect(find.text('Belum ada langganan tidak aktif'), findsOneWidget);
      expect(
        find.text(
          'Langganan yang dijeda, dibatalkan, atau berakhir tampil di sini.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('pilihan nonaktif selama loading', (tester) async {
      await pumpScreen(tester);

      final button = tester.widget<SegmentedButton<SubscriptionListFilter>>(
        find.byType(SegmentedButton<SubscriptionListFilter>),
      );
      expect(button.onSelectionChanged, isNull);
    });

    testWidgets('bergaya iOS di iPhone', (tester) async {
      await pumpScreen(tester, platform: TargetPlatform.iOS);
      repo.emit(mixed);
      await tester.pump();

      expect(
        find.byType(CupertinoSlidingSegmentedControl<SubscriptionListFilter>),
        findsOneWidget,
      );
      expect(
        find.byType(SegmentedButton<SubscriptionListFilter>),
        findsNothing,
      );

      await showInactive(tester);
      await tester.pumpAndSettle();

      expect(find.text('Disney+'), findsOneWidget);
      expect(find.text('Spotify'), findsNothing);
    });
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
