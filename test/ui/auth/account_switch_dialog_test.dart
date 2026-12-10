import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/services/sync_prefs.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';
import 'package:subscription_tracker/ui/auth/view_models/guarded_sign_in.dart';
import 'package:subscription_tracker/ui/auth/widgets/login_screen.dart';
import 'package:subscription_tracker/ui/auth/widgets/register_screen.dart';
import 'package:subscription_tracker/ui/core/widgets/adaptive_dialog_action.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../helpers/test_providers.dart';

// Tugas B.3.6: dialog penjaga ganti akun (SY-14) tampil di layar Masuk atau
// Daftar, sebelum redirect ke Dashboard. Bergaya iOS di iPhone dan Material
// di Android.

const _otherAccount = AuthSession(
  accessToken: 'token-test',
  userId: 2,
  email: 'lain@test.com',
);

const _dialogText =
    'HP ini masih menyimpan data akun sebelumnya. 1 perubahan belum '
    'terkirim dan akan hilang bila kamu masuk sekarang.';

final _bothPlatforms = TargetPlatformVariant(const {
  TargetPlatform.android,
  TargetPlatform.iOS,
});

Finder get _emailField => find.widgetWithText(TextFormField, 'Email');
Finder get _passwordField => find.widgetWithText(TextFormField, 'Password');

/// Lihat sign_out_dialogs_test.dart: waktu nyata diselipkan supaya Drift dan
/// shared_preferences selesai setelah dialog tertutup.
///
/// [settle] `false` selama dialog terbuka: tombol masih menampilkan loading
/// (animasi tanpa akhir), jadi `pumpAndSettle` tidak pernah selesai.
Future<void> _letRun(WidgetTester tester, {bool settle = true}) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  if (settle) await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  Future<ProviderContainer> pump(WidgetTester tester, Widget screen) async {
    await tester.pumpWidget(
      testProviderScope(
        authRepository: FakeAuthRepository(loginResult: _otherAccount),
        sharedPreferences: {SyncPrefs.lastUserIdKey: testSession.userId},
        child: MaterialApp(
          theme: ThemeData(platform: defaultTargetPlatform),
          home: screen,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byWidget(screen)),
    );
    await tester.runAsync(
      () => container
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
    return container;
  }

  Future<int> rowCount(WidgetTester tester, ProviderContainer c) async {
    final db = c.read(appDatabaseProvider);
    final rows = await tester.runAsync(() => db.select(db.subscriptions).get());
    return rows!.length;
  }

  Future<void> submit(WidgetTester tester, String button) async {
    await tester.enterText(_emailField, 'lain@test.com');
    await tester.enterText(_passwordField, 'rahasia123');
    await tester.tap(find.widgetWithText(FilledButton, button));
    await _letRun(tester, settle: false);
  }

  testWidgets(
    'layar Masuk: dialog dengan jumlah perubahan, Batal disorot; Batal → '
    'tetap di layar Masuk dengan pemberitahuan, isian tetap, data utuh',
    (tester) async {
      final c = await pump(tester, const LoginScreen());

      await submit(tester, 'Masuk');

      expect(find.text('Masuk dengan akun lain?'), findsOneWidget);
      expect(find.text(_dialogText), findsOneWidget);
      final cancel = find.widgetWithText(AdaptiveDialogAction, 'Batal');
      expect(tester.widget<AdaptiveDialogAction>(cancel).isDefault, isTrue);
      expect(
        tester
            .widget<AdaptiveDialogAction>(
              find.widgetWithText(AdaptiveDialogAction, 'Hapus dan masuk'),
            )
            .isDestructive,
        isTrue,
      );
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      } else {
        expect(find.byType(CupertinoAlertDialog), findsNothing);
        expect(find.byWidgetPredicate((w) => w is AlertDialog), findsOneWidget);
      }

      await tester.tap(cancel);
      await _letRun(tester);

      expect(find.text('Masuk dengan akun lain?'), findsNothing);
      expect(find.text(switchCancelledMessage), findsOneWidget);
      expect(find.text('lain@test.com'), findsOneWidget);
      expect(c.read(authSessionProvider).value, isNull);
      expect(await rowCount(tester, c), 1);
    },
    variant: _bothPlatforms,
  );

  testWidgets(
    'layar Masuk: "Hapus dan masuk" → data lama dihapus, sesi akun baru',
    (tester) async {
      final c = await pump(tester, const LoginScreen());

      await submit(tester, 'Masuk');
      await tester.tap(
        find.widgetWithText(AdaptiveDialogAction, 'Hapus dan masuk'),
      );
      await _letRun(tester);

      expect(c.read(authSessionProvider).value, _otherAccount);
      expect(await rowCount(tester, c), 0);
    },
    variant: _bothPlatforms,
  );

  testWidgets(
    'layar Daftar: dialog yang sama; "Hapus dan masuk" → sesi akun baru',
    (tester) async {
      final c = await pump(tester, const RegisterScreen());

      await submit(tester, 'Daftar');

      expect(find.text(_dialogText), findsOneWidget);
      await tester.tap(
        find.widgetWithText(AdaptiveDialogAction, 'Hapus dan masuk'),
      );
      await _letRun(tester);

      expect(c.read(authSessionProvider).value, _otherAccount);
      expect(await rowCount(tester, c), 0);
    },
    variant: _bothPlatforms,
  );
}
