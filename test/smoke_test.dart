import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/app.dart';
import 'package:subscription_tracker/ui/core/themes/app_theme.dart';

void main() {
  testWidgets('aplikasi tampil dengan judul', (tester) async {
    await tester.pumpWidget(const SubscriptionTrackerApp());

    expect(find.text('Subscription Tracker'), findsOneWidget);
  });

  testWidgets('locale aktif id_ID (BR-12)', (tester) async {
    await tester.pumpWidget(const SubscriptionTrackerApp());

    final context = tester.element(find.byType(Scaffold));
    expect(Localizations.localeOf(context), const Locale('id', 'ID'));
  });

  test('tema terang dan gelap memakai Material 3 (NFR-04)', () {
    expect(AppTheme.light.useMaterial3, isTrue);
    expect(AppTheme.light.colorScheme.brightness, Brightness.light);
    expect(AppTheme.dark.useMaterial3, isTrue);
    expect(AppTheme.dark.colorScheme.brightness, Brightness.dark);
  });
}
