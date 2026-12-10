import '../../utils/serial_task_queue.dart';
import '../repositories/local_account_data_store.dart';
import 'notification_service.dart';
import 'sync_prefs.dart';

/// Data langganan di HP milik akun yang sedang atau terakhir masuk (tugas
/// B.3.6, S7, SY-11 – SY-14, architecture.md 7.4.6).
///
/// Dipakai alur Keluar dan penjaga ganti akun, supaya keduanya menghapus
/// data dengan urutan yang sama.
class LocalAccountData {
  LocalAccountData({
    required this._store,
    required this._notifications,
    required this._reminderQueue,
    required this._prefs,
  });

  final LocalAccountDataStore _store;
  final NotificationService _notifications;
  final SerialTaskQueue _reminderQueue;
  final SyncPrefs _prefs;

  /// Perubahan yang akan hilang bila data dihapus sekarang (belum terkirim
  /// dan gagal disinkronkan).
  Future<int> unsentCount() => _store.unsentCount();

  /// Menghapus semua langganan dari HP, membatalkan semua pengingat, dan
  /// mengosongkan status sinkron. `last_user_id` tidak disentuh. Tidak ada
  /// yang dihapus di server.
  ///
  /// Urutan yang aman (bila satu langkah gagal, error diteruskan dan langkah
  /// berikutnya tidak dijalankan):
  /// 1. Di dalam antrean pengingat, supaya penjadwalan dari repository tidak
  ///    menyelinap di antaranya: `cancelAll`, lalu hapus semua baris dalam
  ///    satu transaksi. `cancelAll` gagal → tidak ada yang berubah. Hapus
  ///    gagal → data utuh; pengingatnya terjadwal lagi oleh `rescheduleAll`
  ///    saat aplikasi dibuka atau setelah sinkron.
  /// 2. Status sinkron di shared_preferences.
  Future<void> erase() async {
    await _reminderQueue.run(() async {
      await _notifications.cancelAll();
      await _store.deleteAllSubscriptions();
    });
    await _prefs.clearSyncStatus();
  }

  /// Pemeriksaan penjaga ganti akun untuk [userId] yang baru saja masuk
  /// (SY-14).
  ///
  /// - Belum ada `last_user_id` (data tahap 1, B.2, atau HP dari B.3.5 yang
  ///   belum pernah masuk lagi) atau akun yang sama → [SignInAllowed]; data
  ///   tanpa pemilik diunggah ke akun ini (7.4.5).
  /// - Akun lain → [PreviousAccountData] dengan jumlah perubahan yang akan
  ///   hilang. Data dan status sinkron akun sebelumnya harus dihapus dulu,
  ///   walaupun tabelnya kosong (status sinkron tetap milik akun itu).
  Future<SignInCheck> checkSignIn(int userId) async {
    final owner = await _prefs.lastUserId();
    if (owner == null || owner == userId) return const SignInAllowed();
    return PreviousAccountData(unsent: await _store.unsentCount());
  }

  /// Mencatat [userId] sebagai pemilik data di HP ini.
  Future<void> rememberOwner(int userId) => _prefs.setLastUserId(userId);

  /// Sesi yang dipulihkan dari HP untuk [userId] boleh dipakai bila
  /// `last_user_id` sama, atau belum ada (HP yang naik dari B.3.5 dalam
  /// keadaan masuk; [userId] lalu dicatat sebagai pemilik).
  ///
  /// `false` untuk akun lain: sesi itu tersimpan tanpa lewat penjaga
  /// (aplikasi ditutup saat dialog penjaga terbuka, atau token gagal
  /// dihapus setelah Batal).
  Future<bool> acceptRestored(int userId) async {
    final owner = await _prefs.lastUserId();
    if (owner == userId) return true;
    if (owner != null) return false;
    await _prefs.setLastUserId(userId);
    return true;
  }
}

/// Hasil [LocalAccountData.checkSignIn].
sealed class SignInCheck {
  const SignInCheck();
}

/// Boleh langsung masuk.
final class SignInAllowed extends SignInCheck {
  const SignInAllowed();
}

/// HP masih menyimpan data dan status sinkron akun lain. [unsent] > 0 →
/// tanyakan dulu sebelum menghapus.
final class PreviousAccountData extends SignInCheck {
  const PreviousAccountData({required this.unsent});

  final int unsent;
}
