import 'package:shared_preferences/shared_preferences.dart';

/// Status sinkronisasi yang disimpan di shared_preferences (tugas B.3.5):
/// waktu sinkron terakhir untuk bagian Akun (SY-10) dan penanda unggah
/// pertama (SY-2, architecture.md 7.4.5).
///
/// Terpisah dari `SettingsService`, karena itu pengaturan pengguna, sedangkan
/// ini catatan petugas sinkronisasi. B.3.6 mengosongkan ketiga kunci saat
/// Keluar dan saat penjaga ganti akun membersihkan data.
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
