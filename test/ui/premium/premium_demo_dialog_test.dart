import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/ui/premium/widgets/premium_demo_dialog.dart';

// Tugas P.2 (requirements.md bagian 6): dialog "Pembayaran tidak tersedia di
// versi demo", gaya Material di Android dan Cupertino di iOS, seperti
// dialog Keluar.
void main() {
  const title = 'Pembayaran tidak tersedia di versi demo';
  const content =
      'Ini versi demo untuk presentasi. Tidak ada tagihan, '
      'dan status akun tidak berubah.';

  Future<void> openDialog(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: defaultTargetPlatform),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showPremiumDemoDialog(context),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'judul, isi, satu tombol "Mengerti"; menutup dialog',
    (tester) async {
      await openDialog(tester);

      expect(find.text(title), findsOneWidget);
      expect(find.text(content), findsOneWidget);
      expect(find.text('Mengerti'), findsOneWidget);

      await tester.tap(find.text('Mengerti'));
      await tester.pumpAndSettle();
      expect(find.text(title), findsNothing);
      expect(find.text('Buka'), findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('iOS: CupertinoAlertDialog, "Mengerti" tombol bawaan', (
    tester,
  ) async {
    await openDialog(tester);

    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    final action = tester.widget<CupertinoDialogAction>(
      find.widgetWithText(CupertinoDialogAction, 'Mengerti'),
    );
    expect(action.isDefaultAction, isTrue);
    expect(action.isDestructiveAction, isFalse);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('Android: AlertDialog Material dengan TextButton', (
    tester,
  ) async {
    await openDialog(tester);

    // AlertDialog.adaptive memakai subkelas privat, jadi dicari lewat `is`;
    // `Dialog` adalah bingkai Material yang dibangunnya.
    expect(find.byWidgetPredicate((w) => w is AlertDialog), findsOneWidget);
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(CupertinoAlertDialog), findsNothing);
    expect(find.widgetWithText(TextButton, 'Mengerti'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets(
    'pembaca layar: judul dan isi terbaca, "Mengerti" tombol',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        await openDialog(tester);

        expect(find.bySemanticsLabel(title), findsOneWidget);
        expect(find.bySemanticsLabel(content), findsOneWidget);
        final button = tester
            .getSemantics(find.text('Mengerti'))
            .getSemanticsData();
        expect(button.flagsCollection.isButton, isTrue);
      } finally {
        semantics.dispose();
      }
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );
}
