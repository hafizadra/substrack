import 'dart:developer';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../data/services/notification_permission_service.dart';
import '../../../domain/logic/reminder_planner.dart';
import '../../core/notification_permission_status_provider.dart';

part 'reminder_banner_view_model.g.dart';

/// Hasil tombol "Buka pengaturan" di banner izin.
enum EnableRemindersResult {
  /// Izin aktif (dialog yang baru tampil diizinkan); banner hilang.
  granted,

  /// Dialog baru saja tampil dan ditolak; pengaturan HP tidak dibuka.
  denied,

  /// Pengaturan HP terbuka. Banner hilang sendiri saat pengguna kembali
  /// dengan izin menyala (lewat `refresh` saat resume).
  settingsOpened,

  /// Pengaturan HP tidak bisa dibuka; pengguna perlu membukanya sendiri.
  settingsUnavailable,

  /// Plugin gagal meminta izin.
  failed,

  /// Tombol ditekan lagi saat proses sebelumnya belum selesai.
  busy,
}

/// ViewModel banner "Pengingat tidak aktif" di dashboard (US-04 AC5).
///
/// State: `true` bila banner perlu tampil, yaitu izin notifikasi tidak
/// aktif **dan** ada langganan yang mendapat pengingat
/// ([ReminderPlanner.hasReminders]). Selama status izin belum terbaca,
/// banner tidak tampil. Stream dari `watchAll()`, jadi banner ikut muncul
/// atau hilang saat langganan ditambah, diubah, atau dihapus.
@riverpod
class ReminderBannerViewModel extends _$ReminderBannerViewModel {
  var _isEnabling = false;

  @override
  Stream<bool> build() {
    final enabled = ref.watch(notificationPermissionStatusProvider).value;
    if (enabled != false) return Stream.value(false);
    return ref
        .watch(subscriptionRepositoryProvider)
        .watchAll()
        .map(
          (subscriptions) => subscriptions.any(ReminderPlanner.hasReminders),
        );
  }

  /// Tombol banner. Dialog izin diminta dulu lewat `requestPermissionOnce`,
  /// jadi tampil hanya bila belum pernah dijawab (BR-07). Pengaturan HP
  /// dibuka hanya bila dialog sudah dijawab **sebelum** ketukan ini; bila
  /// dialog baru saja ditolak, pengaturan tidak dibuka.
  Future<EnableRemindersResult> enableReminders() async {
    if (_isEnabling) return EnableRemindersResult.busy;
    _isEnabling = true;
    final permission = ref.read(notificationPermissionServiceProvider);
    final notifications = ref.read(notificationServiceProvider);
    final status = ref.read(notificationPermissionStatusProvider.notifier);
    try {
      switch (await permission.requestPermissionOnce()) {
        case PermissionRequestResult.granted:
          await status.refresh();
          return EnableRemindersResult.granted;
        case PermissionRequestResult.denied:
          return EnableRemindersResult.denied;
        case PermissionRequestResult.failed:
          return EnableRemindersResult.failed;
        case PermissionRequestResult.previouslyDenied:
          return await _openSettings(notifications.openNotificationSettings);
      }
    } finally {
      _isEnabling = false;
    }
  }

  static Future<EnableRemindersResult> _openSettings(
    Future<bool> Function() open,
  ) async {
    try {
      return await open()
          ? EnableRemindersResult.settingsOpened
          : EnableRemindersResult.settingsUnavailable;
    } on Exception catch (error, stackTrace) {
      log(
        'Pengaturan notifikasi gagal dibuka',
        name: 'ReminderBanner',
        error: error,
        stackTrace: stackTrace,
      );
      return EnableRemindersResult.settingsUnavailable;
    }
  }
}
