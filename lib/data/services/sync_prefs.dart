import 'package:shared_preferences/shared_preferences.dart';

/// Status sinkronisasi yang disimpan di shared_preferences (tugas B.3.5):
/// waktu sinkron terakhir untuk bagian Akun (SY-10) dan penanda unggah
/// pertama (SY-2, architecture.md 7.4.5).
///
/// Terpisah dari `SettingsService`, karena itu pengaturan pengguna, sedangkan
/// ini catatan petugas sinkronisasi. [clearSyncStatus] (B.3.6) mengosongkan
/// ketiga kunci status saat Keluar dan saat penjaga ganti akun membersihkan
/// data.
///
/// [lastUserIdKey] (B.3.6, SY-14) mencatat pemilik data di HP dan sengaja
/// **tidak** ikut dikosongkan.
class SyncPrefs {
  /// Waktu putaran terakhir yang selesai tanpa berhenti, dalam milidetik
  /// sejak epoch (`int`).
  static const lastSyncedAtKey = 'last_synced_at';

  /// `true` setelah putaran pertama yang tuntas; sejak itu pemberitahuan
  /// unggah pertama tidak pernah muncul lagi.
  static const initialUploadDoneKey = 'initial_upload_done';

  /// Jumlah langganan yang sudah terunggah sebelum putaran pertama yang
  /// tuntas (unggahan yang terputus di tengah ikut dihitung).
  static const initialUploadCountKey = 'initial_upload_count';

  /// `id` server akun terakhir yang masuk di HP ini (`int`), untuk penjaga
  /// ganti akun (SY-14, architecture.md 7.4.6).
  static const lastUserIdKey = 'last_user_id';

  /// Akun terakhir yang masuk; `null` bila belum pernah ada yang masuk
  /// sejak B.3.6 (data tahap 1 atau HP yang naik dari B.3.5).
  Future<int?> lastUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(lastUserIdKey);
  }

  Future<void> setLastUserId(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(lastUserIdKey, userId);
  }

  /// Mengosongkan waktu sinkron terakhir dan penanda unggah pertama, supaya
  /// akun berikutnya tidak melihat status akun sebelumnya. [lastUserIdKey]
  /// tidak disentuh.
  Future<void> clearSyncStatus() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(lastSyncedAtKey);
    await prefs.remove(initialUploadDoneKey);
    await prefs.remove(initialUploadCountKey);
  }

  /// Waktu sinkron terakhir yang berhasil; `null` bila belum pernah.
  Future<DateTime?> lastSyncedAt() async {
    final prefs = await SharedPreferences.getInstance();
    final millis = prefs.getInt(lastSyncedAtKey);
    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  }

  Future<void> setLastSyncedAt(DateTime value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(lastSyncedAtKey, value.millisecondsSinceEpoch);
  }

  /// Mencatat [uploaded] langganan yang terunggah di satu putaran (SY-2).
  ///
  /// Selama penanda belum diisi, jumlahnya ditambahkan. Bila putaran itu
  /// [completed] (selesai tanpa berhenti), penanda diisi dan totalnya
  /// dikembalikan bila lebih dari 0, untuk pemberitahuan "N langganan di HP
  /// ini disimpan ke akunmu.". Selain itu `null`.
  Future<int?> recordUploads(int uploaded, {required bool completed}) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(initialUploadDoneKey) ?? false) return null;
    final total = (prefs.getInt(initialUploadCountKey) ?? 0) + uploaded;
    if (!completed) {
      if (uploaded > 0) await prefs.setInt(initialUploadCountKey, total);
      return null;
    }
    await prefs.setBool(initialUploadDoneKey, true);
    await prefs.remove(initialUploadCountKey);
    return total > 0 ? total : null;
  }
}
