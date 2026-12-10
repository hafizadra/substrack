import 'dart:async';

/// Kabar "langganan baru saja disimpan, diubah, atau dihapus di HP ini"
/// (tugas B.3.5), dari `SchedulingSubscriptionRepository` ke `SyncTrigger`.
///
/// Sengaja berdiri sendiri tanpa dependensi, seperti
/// `SessionRejectionSignal`: repository hanya memanggil [notify], dan pemicu
/// sinkronisasi mendengarkan [changes]. Kalau repository memegang pemicu
/// langsung, provider-nya melingkar (pemicu → petugas sinkronisasi →
/// rutinitas harian → repository).
class LocalChangeSignal {
  final _changes = StreamController<void>.broadcast();

  /// Satu event untuk setiap perubahan yang berhasil disimpan.
  Stream<void> get changes => _changes.stream;

  /// Dipanggil setelah perubahan tersimpan. Diabaikan setelah [close].
  void notify() {
    if (_changes.isClosed) return;
    _changes.add(null);
  }

  Future<void> close() => _changes.close();
}
