import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';

part 'settings_view_model.g.dart';

/// Hasil tombol "Kirim notifikasi uji".
enum TestNotificationResult { scheduled, permissionDenied, failed }

/// ViewModel layar Pengaturan. State: `true` selama notifikasi uji sedang
/// dijadwalkan. Pengaturan jarak pengingat bawaan menyusul di tugas 6.4.
@riverpod
class SettingsViewModel extends _$SettingsViewModel {
  /// Jeda notifikasi uji: cukup lama untuk keluar dari aplikasi dulu.
  static const testDelay = Duration(minutes: 1);

  @override
  bool build() => false;

  /// Meminta izin notifikasi, lalu menjadwalkan notifikasi uji [testDelay]
  /// dari sekarang. Hanya untuk uji manual di mode debug (tugas 6.1, 6.5).
  Future<TestNotificationResult> sendTestNotification() async {
    if (state) return TestNotificationResult.failed;
    state = true;
    final service = ref.read(notificationServiceProvider);
    final result = await AsyncValue.guard(() async {
      if (!await service.requestPermission()) {
        return TestNotificationResult.permissionDenied;
      }
      await service.scheduleTest(testDelay);
      return TestNotificationResult.scheduled;
    });
    if (ref.mounted) state = false;
    return result.value ?? TestNotificationResult.failed;
  }
}
