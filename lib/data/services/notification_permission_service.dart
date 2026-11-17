import 'dart:developer';

import 'package:shared_preferences/shared_preferences.dart';

import 'notification_service.dart';

/// Hasil [NotificationPermissionService.requestPermissionOnce].
enum PermissionRequestResult {
  /// Notifikasi diizinkan: sudah sejak awal, atau baru saja di dialog.
  granted,

  /// Dialog baru saja tampil dan ditolak.
  denied,

  /// Dialog sudah pernah dijawab sebelumnya, jadi tidak tampil lagi
  /// (BR-07). Izin hanya bisa dinyalakan lewat pengaturan HP.
  previouslyDenied,

  /// Plugin gagal; dialog belum dijawab, jadi permintaan berikutnya mencoba
  /// lagi.
  failed;

  bool get isGranted => this == granted;
}

/// Menjaga agar dialog izin notifikasi hanya tampil sekali di semua
/// platform (BR-07), termasuk Android 13+ yang bisa menampilkan dialog lagi
/// setelah penolakan pertama.
///
/// ViewModel memanggil [requestPermissionOnce]; penandanya disimpan di
/// shared_preferences.
class NotificationPermissionService {
  NotificationPermissionService(this._notifications);

  /// Kunci penanda "dialog izin sudah dijawab".
  static const requestedKey = 'notification_permission_requested';

  final NotificationService _notifications;

  /// Meminta izin notifikasi paling banyak sekali.
  ///
  /// - Sudah diizinkan (misalnya lewat pengaturan HP): dialog tidak tampil,
  ///   hasil [PermissionRequestResult.granted].
  /// - Dialog pernah dijawab: dialog tidak tampil lagi, hasil
  ///   [PermissionRequestResult.previouslyDenied].
  /// - Selain itu dialog tampil, dan penanda ditulis setelah dijawab. Hasil
  ///   [PermissionRequestResult.granted] atau [PermissionRequestResult.denied].
  ///
  /// Error plugin ([Exception]) dicatat dan menghasilkan
  /// [PermissionRequestResult.failed] tanpa menulis penanda, sehingga simpan
  /// berikutnya mencoba lagi. Penolakan maupun error tidak boleh menghentikan
  /// penyimpanan langganan.
  Future<PermissionRequestResult> requestPermissionOnce() async {
    try {
      if (await _notifications.areNotificationsEnabled()) {
        return PermissionRequestResult.granted;
      }
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(requestedKey) ?? false) {
        return PermissionRequestResult.previouslyDenied;
      }
      final granted = await _notifications.requestPermission();
      await prefs.setBool(requestedKey, true);
      return granted
          ? PermissionRequestResult.granted
          : PermissionRequestResult.denied;
    } on Exception catch (error, stackTrace) {
      log(
        'Izin notifikasi gagal diminta',
        name: 'NotificationPermissionService',
        error: error,
        stackTrace: stackTrace,
      );
      return PermissionRequestResult.failed;
    }
  }
}
