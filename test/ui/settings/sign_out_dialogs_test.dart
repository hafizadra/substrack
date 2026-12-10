import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/services/sync_prefs.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';
import 'package:subscription_tracker/ui/core/widgets/adaptive_dialog_action.dart';
import 'package:subscription_tracker/ui/settings/widgets/settings_screen.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../fakes/fake_subscription_server.dart';
import '../../helpers/test_providers.dart';

// Tugas B.3.6: dialog Keluar di bagian Akun (S7, SY-11, SY-12), bergaya iOS
// di iPhone dan Material di Android.

final _bothPlatforms = TargetPlatformVariant(const {
  TargetPlatform.android,
  TargetPlatform.iOS,
});

/// Setelah dialog terakhir tertutup tidak ada frame lagi, jadi
/// `pumpAndSettle` berhenti sebelum penghapusan (Drift, shared_preferences)
/// selesai. Waktu nyata diselipkan di antara pump.
Future<void> letEraseRun(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}

void main() {
  late FakeSubscriptionServer server;

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  setUp(() => server = FakeSubscriptionServer());

  Future<ProviderContainer> pumpAccount(WidgetTester tester) async {
    await tester.pumpWidget(
      testProviderScope(
        authRepository: FakeAuthRepository(storedSession: testSession),
        httpAdapter: server,
        sharedPreferences: {SyncPrefs.lastUserIdKey: testSession.userId},
        child: MaterialApp(
          theme: ThemeData(platform: defaultTargetPlatform),
          home: const SettingsScreen(showDebugTools: false),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(SettingsScreen)),
    );
  }

  Future<void> addPending(WidgetTester tester, ProviderContainer c) =>
      tester.runAsync(
        () => c
            .read(subscriptionRepositoryProvider)
            .add(
              Subscription(
                name: 'Spotify',
                priceIdr: 54990,
                billingPeriod: BillingPeriod.monthly,
                billingDay: 15,
                nextPaymentDate: DateTime.utc(2030, 1, 15),
                status: SubscriptionStatus.active,
                statusChangedAt: DateTime.utc(2026, 12, 1),
                createdAt: DateTime(2000),
                updatedAt: DateTime(2000),
              ),
            ),
      );

  Future<int> rowCount(WidgetTester tester, ProviderContainer c) async {
    final db = c.read(appDatabaseProvider);
    final rows = await tester.runAsync(() => db.select(db.subscriptions).get());
    return rows!.length;
  }

  Future<void> confirmSignOut(WidgetTester tester) async {
    final tile = find.widgetWithText(ListTile, 'Keluar');
    await tester.scrollUntilVisible(tile, 100);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AdaptiveDialogAction, 'Keluar'));
  }

  testWidgets('dialog pertama berisi teks S7', (tester) async {
    await pumpAccount(tester);
    final tile = find.widgetWithText(ListTile, 'Keluar');
    await tester.scrollUntilVisible(tile, 100);
    await tester.tap(tile);
    await tester.pumpAndSettle();

    expect(find.text('Keluar dari akun?'), findsOneWidget);
    expect(
      find.text(
        'Data langganan akan dihapus dari HP ini. '
        'Data tetap tersimpan di akunmu.',
      ),
      findsOneWidget,
    );
  }, variant: _bothPlatforms);

  testWidgets(
    'selama putaran: dialog "Mengirim perubahan…" yang tidak bisa ditutup '
    'tombol kembali; setelah selesai dialog hilang dan sesi berakhir',
    (tester) async {
      final c = await pumpAccount(tester);
      final hold = server.hold('GET');

      await confirmSignOut(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Mengirim perubahan…'), findsOneWidget);
      expect(
        find.byType(
          defaultTargetPlatform == TargetPlatform.iOS
              ? CupertinoActivityIndicator
              : CircularProgressIndicator,
        ),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Mengirim perubahan…'), findsOneWidget);

      hold.release();
      await tester.pumpAndSettle();

      expect(find.text('Mengirim perubahan…'), findsNothing);
      expect(c.read(authSessionProvider).value, isNull);
    },
    variant: _bothPlatforms,
  );

  testWidgets(
    'SY-12: perubahan belum terkirim → dialog kedua dengan jumlahnya, Batal '
    'disorot; Batal → tetap masuk, data utuh; lalu "Keluar dan hapus"',
    (tester) async {
      final c = await pumpAccount(tester);
      await addPending(tester, c);
      server.offline = true;

      await confirmSignOut(tester);
      await tester.pumpAndSettle();

      expect(find.text('Mengirim perubahan…'), findsNothing);
      expect(find.text('Perubahan belum terkirim'), findsOneWidget);
      expect(
        find.text(
          '1 perubahan belum terkirim dan akan hilang bila keluar sekarang.',
        ),
        findsOneWidget,
      );
      final cancel = find.widgetWithText(AdaptiveDialogAction, 'Batal');
      expect(tester.widget<AdaptiveDialogAction>(cancel).isDefault, isTrue);
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final action = tester.widget<CupertinoDialogAction>(
          find.widgetWithText(CupertinoDialogAction, 'Batal'),
        );
        expect(action.isDefaultAction, isTrue);
        final discard = tester.widget<CupertinoDialogAction>(
          find.widgetWithText(CupertinoDialogAction, 'Keluar dan hapus'),
        );
        expect(discard.isDestructiveAction, isTrue);
      } else {
        final button = tester.widget<TextButton>(
          find.widgetWithText(TextButton, 'Batal'),
        );
        expect(button.autofocus, isTrue);
      }

      await tester.tap(cancel);
      await tester.pumpAndSettle();

      expect(find.text('Perubahan belum terkirim'), findsNothing);
      expect(c.read(authSessionProvider).value, isNotNull);
      expect(find.text(testSession.email), findsOneWidget);
      expect(await rowCount(tester, c), 1);

      await confirmSignOut(tester);
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(AdaptiveDialogAction, 'Keluar dan hapus'),
      );
      await letEraseRun(tester);

      expect(c.read(authSessionProvider).value, isNull);
      expect(await rowCount(tester, c), 0);
    },
    variant: _bothPlatforms,
  );
}
