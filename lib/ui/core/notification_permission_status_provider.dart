import 'dart:developer';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/providers.dart';

part 'notification_permission_status_provider.g.dart';

/// `true` bila notifikasi aplikasi ini diizinkan. Dibaca banner izin di
/// dashboard (US-04 AC5).
///
/// Nilai awal dibaca saat provider pertama dipakai. `SubscriptionTrackerApp`
/// memanggil [refresh] setiap kali aplikasi kembali dari latar belakang,
/// misalnya dari pengaturan HP, supaya banner hilang sendiri setelah izin
/// dinyalakan. `keepAlive` agar nilai sebelumnya tetap ada untuk mendeteksi
/// perubahan izin.
@Riverpod(keepAlive: true)
class NotificationPermissionStatus extends _$NotificationPermissionStatus {
  @override
  Future<bool> build() =>
      ref.watch(notificationServiceProvider).areNotificationsEnabled();

  /// Membaca ulang izin tanpa dialog (BR-07).
  ///
  /// Bila izin berubah dari ditolak menjadi diizinkan, semua pengingat
  /// dijadwalkan ulang lewat antrean yang sama dengan simpan/ubah/hapus
  /// (BR-11, tugas 6.3). Di iOS jadwal yang dibuat saat izin belum ada hilang,
  /// jadi tanpa langkah ini pengingat baru kembali saat aplikasi dibuka ulang.
  /// Bila nilai sebelumnya belum ada (awal aplikasi), tidak ada jadwal ulang:
  /// rutinitas harian sudah menjadwalkan ulang saat aplikasi dimulai.
  ///
  /// Error plugin atau database ([Exception]) dicatat; nilai lama tetap
  /// dipakai.
  Future<void> refresh() async {
    final notifications = ref.read(notificationServiceProvider);
    final bool enabled;
    try {
      enabled = await notifications.areNotificationsEnabled();
    } on Exception catch (error, stackTrace) {
      _log('Izin notifikasi gagal diperiksa', error, stackTrace);
      return;
    }
    if (!ref.mounted) return;
    // Nilai lama dibaca setelah await, supaya dua refresh yang bersamaan
    // (resume dan tombol banner) tidak menjadwalkan ulang dua kali.
    final wasDenied = state.value == false;
    state = AsyncData(enabled);
    if (!wasDenied || !enabled) return;

    final maintenance = ref.read(subscriptionMaintenanceServiceProvider);
    try {
      await maintenance.rescheduleAll();
    } on Exception catch (error, stackTrace) {
      _log('Jadwal ulang setelah izin diberikan gagal', error, stackTrace);
    }
  }

  static void _log(String message, Object error, StackTrace stackTrace) => log(
    message,
    name: 'NotificationPermission',
    error: error,
    stackTrace: stackTrace,
  );
}
