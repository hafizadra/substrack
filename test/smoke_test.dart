import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/app.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/ui/core/themes/app_theme.dart';
import 'package:subscription_tracker/ui/dashboard/widgets/dashboard_screen.dart';
import 'package:subscription_tracker/data/services/notification_permission_service.dart';

import 'fakes/fake_notification_service.dart';
import 'helpers/test_providers.dart';

/// Aplikasi penuh dengan database in-memory. Dashboard membaca database
/// sejak tugas 4.1, dan database asli butuh plugin platform yang tidak ada di
/// `flutter test` (lihat app_shell_test.dart).
Future<void> _pumpApp(WidgetTester tester) async {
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

void main() {
  testWidgets('aplikasi tampil dengan layar Dashboard', (tester) async {
    await _pumpApp(tester);

    expect(find.byType(DashboardScreen), findsOneWidget);
  });

  testWidgets('locale aktif id_ID (BR-12)', (tester) async {
    await _pumpApp(tester);

    final context = tester.element(find.byType(DashboardScreen));
    expect(Localizations.localeOf(context), const Locale('id', 'ID'));
  });

  test('tema terang dan gelap memakai Material 3 (NFR-04)', () {
    expect(AppTheme.light.useMaterial3, isTrue);
    expect(AppTheme.light.colorScheme.brightness, Brightness.light);
    expect(AppTheme.dark.useMaterial3, isTrue);
    expect(AppTheme.dark.colorScheme.brightness, Brightness.dark);
  });
}
