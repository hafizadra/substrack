import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/app.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/ui/dashboard/widgets/dashboard_screen.dart';
import 'package:subscription_tracker/ui/settings/widgets/settings_screen.dart';
import 'package:subscription_tracker/ui/subscriptions/widgets/subscription_list_screen.dart';
import 'package:subscription_tracker/data/services/notification_permission_service.dart';

import '../fakes/fake_notification_service.dart';
import '../helpers/test_providers.dart';

Future<void> _pumpApp(WidgetTester tester) async {
  // Tab Langganan membaca database. Database asli butuh plugin platform yang
  // tidak ada di `flutter test`, jadi dipakai database in-memory.
  // closeStreamsSynchronously: stream Drift ditutup tanpa timer tertunda.
  final db = AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
  addTearDown(db.close);

  final notifications = FakeNotificationService();

  await tester.pumpWidget(
    testProviderScope(
      notifications: notifications,
      // Izin lewat NotificationPermissionService asli (BR-07).
      permission: NotificationPermissionService(notifications),
      database: db,
      child: const SubscriptionTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _tab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

void main() {
  testWidgets('bottom navigation menampilkan 3 tab', (tester) async {
    await _pumpApp(tester);

    expect(find.byType(NavigationDestination), findsNWidgets(3));
    expect(_tab('Dashboard'), findsOneWidget);
    expect(_tab('Langganan'), findsOneWidget);
    expect(_tab('Pengaturan'), findsOneWidget);
  });

  testWidgets('tab Dashboard terbuka pertama kali', (tester) async {
    await _pumpApp(tester);

    expect(find.byType(DashboardScreen), findsOneWidget);
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 0);
  });

  testWidgets('tap tab membuka layar yang sesuai', (tester) async {
    await _pumpApp(tester);

    await tester.tap(_tab('Langganan'));
    await tester.pumpAndSettle();
    expect(find.byType(SubscriptionListScreen), findsOneWidget);

    await tester.tap(_tab('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);

    await tester.tap(_tab('Dashboard'));
    await tester.pumpAndSettle();
    expect(find.byType(DashboardScreen), findsOneWidget);
  });
}
