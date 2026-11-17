import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/ui/settings/widgets/settings_screen.dart';

import '../../fakes/fake_notification_service.dart';

Future<void> _pump(
  WidgetTester tester,
  FakeNotificationService notifications, {
  required bool showDebugTools,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [notificationServiceProvider.overrideWithValue(notifications)],
      child: MaterialApp(home: SettingsScreen(showDebugTools: showDebugTools)),
    ),
  );
}

void main() {
  testWidgets('tombol uji tidak tampil di luar mode debug', (tester) async {
    await _pump(tester, FakeNotificationService(), showDebugTools: false);

    expect(find.text('Kirim notifikasi uji'), findsNothing);
  });

  testWidgets('ketuk tombol uji → dijadwalkan dan muncul pesan', (
    tester,
  ) async {
    final notifications = FakeNotificationService();
    await _pump(tester, notifications, showDebugTools: true);

    await tester.tap(find.text('Kirim notifikasi uji'));
    await tester.pumpAndSettle();

    expect(notifications.testDelays, hasLength(1));
    expect(
      find.text('Notifikasi uji dijadwalkan. Keluar dari aplikasi dan tunggu.'),
      findsOneWidget,
    );
  });

  testWidgets('BR-07: izin ditolak → pesan izin ditolak', (tester) async {
    final notifications = FakeNotificationService(permissionGranted: false);
    await _pump(tester, notifications, showDebugTools: true);

    await tester.tap(find.text('Kirim notifikasi uji'));
    await tester.pumpAndSettle();

    expect(
      find.text('Izin notifikasi ditolak. Aktifkan di pengaturan HP.'),
      findsOneWidget,
    );
  });
}
