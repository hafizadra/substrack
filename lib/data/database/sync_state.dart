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

/// Nilai `remoteVersion` untuk baris `pendingCreate` yang POST-nya sudah
/// dikirim tetapi jawabannya belum diterima (B.3.3, architecture.md 7.4.2).
///
/// `version` dari server selalu ≥ 0, jadi nilai ini tidak pernah tertukar
/// dengan versi sungguhan. Selama penanda ini ada, menghapus baris membuat
/// *tombstone* (bukan hapus langsung), karena server mungkin sudah
/// menyimpannya. Penanda ini tidak pernah dikirim ke server: repository
/// mengubahnya menjadi `null` sebelum baris keluar sebagai DTO.
const unconfirmedCreateVersion = -1;
