import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/logic/reminder_planner.dart';

/// Pengaturan ringan aplikasi yang disimpan di shared_preferences.
///
/// Isinya:
/// - jarak pengingat bawaan (tugas 6.4b): nilai awal pilihan pengingat di
///   form tambah langganan. Langganan yang sudah ada tidak ikut berubah saat
///   pengaturan ini diganti;
/// - penanda "pernah menyimpan langganan" untuk petunjuk satu kali di
///   Dashboard kosong (tugas 7.5b).
class SettingsService {
  /// Kunci jarak pengingat bawaan, berisi `int`.
  ///
  /// - Kunci belum ada: belum pernah diatur, dibaca sebagai
  ///   [fallbackReminderDays].
  /// - `0`: pengingat mati. Angka 0 dipakai karena `null` tidak bisa
  ///   disimpan, dan "kunci tidak ada" sudah berarti "belum diatur". 0 bukan
  ///   salah satu [ReminderPlanner.allowedDays], jadi tidak tertukar dengan
  ///   jarak pengingat sungguhan.
  /// - `1`, `3`, `7`: jumlah hari sebelum tagihan (BR-04).
  static const defaultReminderDaysKey = 'default_reminder_days_before';

  /// Nilai yang disimpan untuk "mati"; lihat [defaultReminderDaysKey].
  static const reminderOffValue = 0;

  /// Bawaan bila belum pernah diatur atau nilai tersimpan rusak (BR-04).
  static const fallbackReminderDays = 3;

  /// Jarak pengingat bawaan; `null` = mati (BR-04).
  ///
  /// Nilai tersimpan yang bukan pilihan BR-04 (misalnya 5) dibaca sebagai
  /// [fallbackReminderDays].
  Future<int?> defaultReminderDays() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getInt(defaultReminderDaysKey);
    if (stored == null) return fallbackReminderDays;
    if (stored == reminderOffValue) return null;
    return ReminderPlanner.allowedDays.contains(stored)
        ? stored
        : fallbackReminderDays;
  }

  /// Menyimpan jarak pengingat bawaan; `null` = mati, disimpan sebagai
  /// [reminderOffValue]. Melempar [ArgumentError] bila [days] bukan salah
  /// satu [ReminderPlanner.allowedDays].
  ///
  /// Nilai 7 tetap boleh walaupun tidak sah untuk siklus mingguan: form
  /// menyesuaikannya per siklus (BR-04).
  Future<void> setDefaultReminderDays(int? days) async {
    if (days != null && !ReminderPlanner.allowedDays.contains(days)) {
      throw ArgumentError.value(days, 'days', 'bukan pilihan pengingat');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(defaultReminderDaysKey, days ?? reminderOffValue);
  }

  /// Kunci penanda pengguna pernah menyimpan langganan, berisi `bool`.
  ///
  /// Hanya pernah diisi `true` dan tidak pernah dihapus, jadi petunjuk di
  /// Dashboard kosong tidak muncul lagi meski semua langganan dihapus.
  static const hasSavedSubscriptionKey = 'has_saved_subscription';

  /// `true` bila pengguna pernah menyimpan langganan; `false` bila kunci
  /// belum ada.
  Future<bool> hasSavedSubscription() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(hasSavedSubscriptionKey) ?? false;
  }

  /// Mencatat bahwa pengguna sudah pernah menyimpan langganan.
  Future<void> markSubscriptionSaved() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(hasSavedSubscriptionKey, true);
  }
}
