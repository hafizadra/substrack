/// Status sinkron satu baris langganan (architecture.md 7.4.2).
///
/// Hanya dikenal tabel Drift, repository lokal, dan petugas sinkronisasi;
/// model domain `Subscription` tidak tahu soal ini. Disimpan sebagai `.name`
/// (contoh `'pendingCreate'`).
enum SyncState {
  /// Isi baris sama dengan server pada `remoteVersion`.
  synced,

  /// Belum pernah terkirim (belum punya `remoteId`).
  pendingCreate,

  /// Sudah ada di server, tetapi diubah di HP setelah sinkron terakhir.
  pendingUpdate,

  /// *Tombstone*: dihapus pengguna, penghapusannya belum sampai ke server.
  /// Tidak pernah ditampilkan.
  pendingDelete,

  /// Ditolak server (400); alasannya di `syncError`.
  failed,
}
