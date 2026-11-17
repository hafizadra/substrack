import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
  // Izin lewat NotificationPermissionService asli (BR-07), yang membaca
  // penandanya dari shared_preferences.
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('tombol uji tidak tampil di luar mode debug', (tester) async {
    await _pump(tester, FakeNotificationService(), showDebugTools: false);

    expect(find.text('Kirim notifikasi uji'), findsNothing);
    expect(find.text('Lihat notifikasi terjadwal'), findsNothing);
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

  testWidgets(
    'lihat notifikasi terjadwal → dialog berisi ID, judul, isi',
    (tester) async {
      final notifications = FakeNotificationService();
      await notifications.scheduleReminder(
        id: 10,
        date: DateTime.utc(2026, 12, 1),
        title: 'Tagihan Spotify 3 hari lagi',
        body: 'Rp54.990 akan ditagih pada 4 Des 2026.',
      );
      await _pump(tester, notifications, showDebugTools: true);

      await tester.tap(find.text('Lihat notifikasi terjadwal'));
      await tester.pumpAndSettle();

      expect(find.text('Notifikasi terjadwal (1)'), findsOneWidget);
      expect(find.text('ID 10 · Tagihan Spotify 3 hari lagi'), findsOneWidget);
      expect(
        find.text('Rp54.990 akan ditagih pada 4 Des 2026.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      expect(find.text('Notifikasi terjadwal (1)'), findsNothing);
      // Android: AlertDialog Material; iOS: CupertinoAlertDialog.
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('tidak ada jadwal → "Tidak ada notifikasi terjadwal"', (
    tester,
  ) async {
    await _pump(tester, FakeNotificationService(), showDebugTools: true);

    await tester.tap(find.text('Lihat notifikasi terjadwal'));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada notifikasi terjadwal'), findsOneWidget);
  });

  testWidgets('plugin gagal → pesan gagal, tanpa dialog', (tester) async {
    final notifications = FakeNotificationService()
      ..pendingError = StateError('plugin');
    await _pump(tester, notifications, showDebugTools: true);

    await tester.tap(find.text('Lihat notifikasi terjadwal'));
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat notifikasi terjadwal.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });
}
