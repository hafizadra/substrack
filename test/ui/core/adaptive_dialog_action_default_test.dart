import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/ui/core/widgets/adaptive_dialog_action.dart';

// Tugas B.3.6: pilihan bawaan yang disorot (Batal sebelum data dihapus,
// SY-12, SY-14).

Future<void> _pump(
  WidgetTester tester,
  TargetPlatform platform, {
  required bool isDefault,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(platform: platform),
      home: Scaffold(
        body: AdaptiveDialogAction(
          label: 'Batal',
          isDefault: isDefault,
          onPressed: () {},
        ),
      ),
    ),
  );
  // Pergantian platform di tema dianimasikan (AnimatedTheme).
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('iOS: isDefault → isDefaultAction (tebal)', (tester) async {
    await _pump(tester, TargetPlatform.iOS, isDefault: true);
    final action = tester.widget<CupertinoDialogAction>(
      find.byType(CupertinoDialogAction),
    );
    expect(action.isDefaultAction, isTrue);
  });

  testWidgets('Android: isDefault → tebal dan fokus awal', (tester) async {
    await _pump(tester, TargetPlatform.android, isDefault: true);
    final button = tester.widget<TextButton>(find.byType(TextButton));
    expect(button.autofocus, isTrue);
    final text = tester.widget<Text>(find.text('Batal'));
    expect(text.style?.fontWeight, FontWeight.bold);
  });

  testWidgets('bawaan false: tampilan lama tidak berubah', (tester) async {
    await _pump(tester, TargetPlatform.iOS, isDefault: false);
    expect(
      tester
          .widget<CupertinoDialogAction>(find.byType(CupertinoDialogAction))
          .isDefaultAction,
      isFalse,
    );

    await _pump(tester, TargetPlatform.android, isDefault: false);
    expect(
      tester.widget<TextButton>(find.byType(TextButton)).autofocus,
      isFalse,
    );
    expect(tester.widget<Text>(find.text('Batal')).style, isNull);
  });
}
