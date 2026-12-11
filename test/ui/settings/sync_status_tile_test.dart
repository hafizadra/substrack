import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/services/sync_prefs.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/settings/widgets/settings_screen.dart';
import 'package:subscription_tracker/ui/settings/widgets/sync_status_tile.dart';

import '../../fakes/fake_subscription_server.dart';
import '../../helpers/test_providers.dart';

// Tugas B.3.5: baris "Sinkronkan sekarang" di bagian Akun, Android dan iOS
// (SY-8, SY-10).

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  const platforms = TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.iOS,
  });

  Subscription netflix({BillingPeriod period = BillingPeriod.monthly}) =>
      Subscription(
        name: 'Netflix',
        priceIdr: 54990,
        billingPeriod: period,
        billingDay: 15,
        nextPaymentDate: DateTime.utc(2030, 1, 15),
        status: SubscriptionStatus.active,
        statusChangedAt: DateTime.utc(2026, 12, 1),
        createdAt: DateTime(2000),
        updatedAt: DateTime(2000),
      );

  Future<void> pumpTile(
    WidgetTester tester,
    FakeSubscriptionServer server, {
    Map<String, Object> sharedPreferences = const {},
  }) async {
    await tester.pumpWidget(
      testProviderScope(
        httpAdapter: server,
        sharedPreferences: sharedPreferences,
        child: const MaterialApp(home: Scaffold(body: SyncStatusTile())),
      ),
    );
    await settle(tester);
  }

  /// Query Drift dan shared_preferences butuh waktu nyata (`runAsync`), Dio
  /// butuh jam palsu test maju (`pump` dengan durasi).
  Future<void> settleFor(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> add(WidgetTester tester, Subscription subscription) async {
    await tester.runAsync(() async {
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SyncStatusTile)),
      );
      await container.read(subscriptionRepositoryProvider).add(subscription);
    });
    await settleFor(tester);
  }

  testWidgets('belum pernah sinkron, tanpa perubahan tertunda', (tester) async {
    await pumpTile(tester, FakeSubscriptionServer());
    await settleFor(tester);

    expect(find.text('Sinkronkan sekarang'), findsOneWidget);
    expect(find.text('Belum pernah disinkronkan'), findsOneWidget);
    expect(find.textContaining('belum terkirim'), findsNothing);
    expect(find.textContaining('gagal'), findsNothing);
  }, variant: platforms);

  testWidgets('server mati: jumlah belum terkirim tampil; tombol menampilkan '
      '"Server tidak dapat dihubungi…" (SY-10)', (tester) async {
    final last = DateTime.now().subtract(const Duration(days: 1));
    await pumpTile(
      tester,
      FakeSubscriptionServer()..offline = true,
      sharedPreferences: {
        SyncPrefs.lastSyncedAtKey: last.millisecondsSinceEpoch,
      },
    );
    await add(tester, netflix());

    expect(find.text('1 perubahan belum terkirim'), findsOneWidget);
    expect(
      find.textContaining('Terakhir disinkronkan kemarin'),
      findsOneWidget,
    );

    await tester.tap(find.text('Sinkronkan sekarang'));
    await settleFor(tester);

    expect(
      find.text(
        'Server tidak dapat dihubungi. Periksa koneksi lalu coba lagi.',
      ),
      findsOneWidget,
    );
    expect(find.text('1 perubahan belum terkirim'), findsOneWidget);
  }, variant: platforms);

  testWidgets('berhasil: indikator adaptif selama putaran, lalu "Sinkronisasi '
      'selesai." dan waktu hari ini', (tester) async {
    final server = FakeSubscriptionServer();
    await pumpTile(tester, server);
    await add(tester, netflix());
    final hold = server.hold('POST');
    var reached = false;
    hold.reached.then((_) => reached = true);

    await tester.tap(find.text('Sinkronkan sekarang'));
    for (var i = 0; i < 20 && !reached; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(reached, isTrue);
    expect(
      find.byType(
        defaultTargetPlatform == TargetPlatform.iOS
            ? CupertinoActivityIndicator
            : CircularProgressIndicator,
      ),
      findsOneWidget,
    );
    hold.release();
    await settleFor(tester);

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(CupertinoActivityIndicator), findsNothing);
    expect(find.text('Sinkronisasi selesai.'), findsOneWidget);
    expect(
      find.textContaining('Terakhir disinkronkan hari ini'),
      findsOneWidget,
    );
    expect(find.textContaining('belum terkirim'), findsNothing);
  }, variant: platforms);

  testWidgets('langganan yang ditolak server: jumlah gagal berwarna error '
      '(SY-8)', (tester) async {
    await pumpTile(tester, FakeSubscriptionServer());
    // YEARLY tanpa bulan tagihan ditolak server (400 VALIDATION).
    await add(tester, netflix(period: BillingPeriod.yearly));

    await tester.tap(find.text('Sinkronkan sekarang'));
    await settleFor(tester);

    final failed = find.text('1 langganan gagal disinkronkan');
    expect(failed, findsOneWidget);
    final context = tester.element(failed);
    expect(
      tester.widget<Text>(failed).style?.color,
      Theme.of(context).colorScheme.error,
    );
  }, variant: platforms);

  testWidgets('tampil di bagian Sinkronisasi, di antara email dan Keluar', (
    tester,
  ) async {
    await tester.pumpWidget(
      testProviderScope(
        child: const MaterialApp(home: SettingsScreen(showDebugTools: false)),
      ),
    );
    await settleFor(tester);
    await tester.scrollUntilVisible(find.text('Sinkronkan sekarang'), 100);

    final email = tester.getTopLeft(find.text(testSession.email)).dy;
    final sync = tester.getTopLeft(find.text('Sinkronkan sekarang')).dy;
    final logout = tester
        .getTopLeft(find.widgetWithText(ListTile, 'Keluar'))
        .dy;
    expect(email < sync && sync < logout, isTrue);
  });
}

/// Satu frame tambahan setelah widget dipasang.
Future<void> settle(WidgetTester tester) => tester.pump();
