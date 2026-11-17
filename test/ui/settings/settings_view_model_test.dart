import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/ui/settings/view_models/settings_view_model.dart';

import '../../fakes/fake_notification_service.dart';

void main() {
  late FakeNotificationService notifications;
  late ProviderContainer container;

  setUp(() {
    notifications = FakeNotificationService();
    container = ProviderContainer(
      overrides: [notificationServiceProvider.overrideWithValue(notifications)],
    );
  });

  tearDown(() => container.dispose());

  SettingsViewModel viewModel() =>
      container.read(settingsViewModelProvider.notifier);

  test('izin diberikan → notifikasi uji dijadwalkan 1 menit lagi', () async {
    final result = await viewModel().sendTestNotification();

    expect(result, TestNotificationResult.scheduled);
    expect(notifications.permissionRequests, 1);
    expect(notifications.testDelays, [const Duration(minutes: 1)]);
    expect(container.read(settingsViewModelProvider), isFalse);
  });

  test('BR-07: izin ditolak → tidak dijadwalkan', () async {
    notifications.permissionGranted = false;

    final result = await viewModel().sendTestNotification();

    expect(result, TestNotificationResult.permissionDenied);
    expect(notifications.testDelays, isEmpty);
  });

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
}
