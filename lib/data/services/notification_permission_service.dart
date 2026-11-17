import 'dart:developer';

import 'package:shared_preferences/shared_preferences.dart';

import 'notification_service.dart';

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

  /// Mengembalikan `true` bila notifikasi diizinkan.
  ///
  /// - Sudah diizinkan (misalnya lewat pengaturan HP): dialog tidak tampil.
  /// - Dialog pernah dijawab: dialog tidak tampil lagi, hasil `false`.
  /// - Selain itu dialog tampil, dan penanda ditulis setelah dijawab.
  ///
  /// Error plugin ([Exception]) dicatat dan menghasilkan `false` tanpa
  /// menulis penanda, sehingga simpan berikutnya mencoba lagi. Penolakan
  /// maupun error tidak boleh menghentikan penyimpanan langganan.
  Future<bool> requestPermissionOnce() async {
    try {
      if (await _notifications.areNotificationsEnabled()) return true;
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(requestedKey) ?? false) return false;
      final granted = await _notifications.requestPermission();
      await prefs.setBool(requestedKey, true);
      return granted;
    } on Exception catch (error, stackTrace) {
      log(
        'Izin notifikasi gagal diminta',
        name: 'NotificationPermissionService',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }
}
