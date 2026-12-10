/// Pintu data untuk Keluar dan penjaga ganti akun (tugas B.3.6, S7, SY-11 –
/// SY-14).
///
/// Terpisah dari `SubscriptionSyncStore` dan `SyncStatusStore`, supaya
/// implementasi lain antarmuka itu (termasuk fake di test) tidak perlu ikut
/// berubah.
abstract interface class LocalAccountDataStore {
  /// Perubahan yang akan hilang bila data dihapus sekarang: `pendingCreate`,
  /// `pendingUpdate`, `pendingDelete` (termasuk tombstone), dan `failed`.
  Future<int> unsentCount();

  /// Menghapus semua baris langganan dalam satu transaksi: semua terhapus
  /// atau tidak ada yang terhapus. Kategori tidak disentuh.
  Future<void> deleteAllSubscriptions();
}
