/// Menjalankan tugas async satu per satu, sesuai urutan masuk.
///
/// Dipakai bersama oleh penjadwalan pengingat di repository dan penjadwalan
/// ulang saat aplikasi dibuka (tugas 6.3), supaya keduanya tidak saling
/// menyela di antara `await` dan menimpa jadwal dengan data lama.
///
/// Tugas di dalam antrean tidak boleh memasukkan tugas lain ke antrean yang
/// sama dan menunggunya: tugas itu baru mulai setelah tugas pemanggil selesai,
/// sehingga keduanya saling menunggu selamanya (deadlock).
class SerialTaskQueue {
  Future<void> _tail = Future.value();

  /// Menjalankan [task] setelah semua tugas sebelumnya selesai. Hasil atau
  /// error [task] diteruskan ke pemanggil; tugas berikutnya tetap berjalan
  /// walaupun [task] gagal.
  Future<T> run<T>(Future<T> Function() task) {
    final result = _tail.then((_) => task());
    // Rantai hanya menunggu tugas selesai. Error-nya sudah sampai ke
    // pemanggil lewat `result`, jadi di sini cukup diabaikan agar antrean
    // tidak macet.
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }
}
