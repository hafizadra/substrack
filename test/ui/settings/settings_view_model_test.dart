import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/services/notification_permission_service.dart';
import 'package:subscription_tracker/ui/settings/view_models/settings_view_model.dart';

import '../../fakes/fake_notification_permission_service.dart';
import '../../fakes/fake_notification_service.dart';

void main() {
  late FakeNotificationService notifications;
  late FakeNotificationPermissionService permission;
  late ProviderContainer container;

  setUp(() {
    notifications = FakeNotificationService();
    permission = FakeNotificationPermissionService();
    container = ProviderContainer(
      overrides: [
        notificationServiceProvider.overrideWithValue(notifications),
        notificationPermissionServiceProvider.overrideWithValue(permission),
      ],
    );
  });

  tearDown(() => container.dispose());

  SettingsViewModel viewModel() =>
      container.read(settingsViewModelProvider.notifier);

  test('izin diberikan → notifikasi uji dijadwalkan 1 menit lagi', () async {
    final result = await viewModel().sendTestNotification();

    expect(result, TestNotificationResult.scheduled);
    // BR-07: lewat requestPermissionOnce yang sama dengan form (tugas 6.2b).
    expect(permission.requests, 1);
    expect(notifications.permissionRequests, 0);
    expect(notifications.testDelays, [const Duration(minutes: 1)]);
    expect(container.read(settingsViewModelProvider), isFalse);
  });

  for (final denied in [
    PermissionRequestResult.denied,
    PermissionRequestResult.previouslyDenied,
  ]) {
    test('BR-07: izin ${denied.name} → tidak dijadwalkan', () async {
      permission.result = denied;

      final result = await viewModel().sendTestNotification();

      expect(result, TestNotificationResult.permissionDenied);
      expect(notifications.testDelays, isEmpty);
    });
  }

  test('plugin gagal → failed, tombol bisa dipakai lagi', () async {
    notifications.scheduleError = StateError('plugin');

    final result = await viewModel().sendTestNotification();

    expect(result, TestNotificationResult.failed);
    expect(container.read(settingsViewModelProvider), isFalse);
  });

  test('state true selama menjadwalkan', () async {
    final pending = viewModel().sendTestNotification();

    expect(container.read(settingsViewModelProvider), isTrue);
    await pending;
    expect(container.read(settingsViewModelProvider), isFalse);
  });

  group('loadPendingNotifications', () {
    test('daftar terjadwal terurut menurut ID', () async {
      // Tugas 6.2: alat debug untuk memeriksa jadwal tanpa adb.
      for (final id in [20, 10]) {
        await notifications.scheduleReminder(
          id: id,
          date: DateTime.utc(2026, 12, 1),
          title: 'Judul $id',
          body: 'Isi $id',
        );
      }

      final pending = await viewModel().loadPendingNotifications();

      expect(pending, [
        (id: 10, title: 'Judul 10', body: 'Isi 10'),
        (id: 20, title: 'Judul 20', body: 'Isi 20'),
      ]);
      expect(permission.requests, 0);
      expect(notifications.permissionRequests, 0);
    });

    test('kosong → daftar kosong', () async {
      expect(await viewModel().loadPendingNotifications(), isEmpty);
    });

    test('plugin gagal → null', () async {
      notifications.pendingError = StateError('plugin');

      expect(await viewModel().loadPendingNotifications(), isNull);
    });
  });
}
