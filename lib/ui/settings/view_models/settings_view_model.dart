import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../data/services/notification_service.dart';
import 'default_reminder_view_model.dart';

part 'settings_view_model.g.dart';

/// Hasil tombol "Kirim notifikasi uji".
enum TestNotificationResult { scheduled, permissionDenied, failed }

/// ViewModel layar Pengaturan. State: `true` selama notifikasi uji sedang
/// dijadwalkan. Pengingat bawaan ada di [DefaultReminderViewModel].
@riverpod
class SettingsViewModel extends _$SettingsViewModel {
  /// Jeda notifikasi uji: cukup lama untuk keluar dari aplikasi dulu.
  static const testDelay = Duration(minutes: 1);

  @override
  bool build() => false;

  /// Meminta izin notifikasi, lalu menjadwalkan notifikasi uji [testDelay]
  /// dari sekarang. Hanya untuk uji manual di mode debug (tugas 6.1, 6.5).
  ///
  /// Izin lewat `requestPermissionOnce` yang sama dengan form (BR-07), supaya
  /// tombol ini tidak menjawab dialog tanpa menulis penandanya.
  Future<TestNotificationResult> sendTestNotification() async {
    if (state) return TestNotificationResult.failed;
    state = true;
    final permission = ref.read(notificationPermissionServiceProvider);
    final service = ref.read(notificationServiceProvider);
    final result = await AsyncValue.guard(() async {
      if (!(await permission.requestPermissionOnce()).isGranted) {
        return TestNotificationResult.permissionDenied;
      }
      await service.scheduleTest(testDelay);
      return TestNotificationResult.scheduled;
    });
    if (ref.mounted) state = false;
    return result.value ?? TestNotificationResult.failed;
  }

  /// Notifikasi yang menunggu jadwal, untuk memeriksa hasil tugas 6.2 tanpa
  /// adb (misalnya di iOS Simulator). `null` bila plugin gagal. Hanya untuk
  /// uji manual di mode debug; tidak meminta izin.
  Future<List<PendingNotification>?> loadPendingNotifications() async {
    final result = await AsyncValue.guard(
      () => ref.read(notificationServiceProvider).pendingNotifications(),
    );
    return result.value;
  }
}
