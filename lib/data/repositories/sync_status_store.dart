/// Jumlah langganan per status sinkron, untuk bagian Akun (tugas B.3.5).
class SyncCounts {
  const SyncCounts({this.pending = 0, this.failed = 0});

  /// Perubahan yang belum terkirim: `pendingCreate`, `pendingUpdate`, dan
  /// `pendingDelete` (termasuk tombstone).
  final int pending;

  /// Langganan yang ditolak server (400), `failed` (SY-8).
  final int failed;

  @override
  bool operator ==(Object other) =>
      other is SyncCounts && other.pending == pending && other.failed == failed;

  @override
  int get hashCode => Object.hash(pending, failed);

  @override
  String toString() => 'SyncCounts(pending: $pending, failed: $failed)';
}

/// Pintu baca status sinkron (tugas B.3.5). Terpisah dari
/// `SubscriptionSyncStore`, supaya implementasi lain antarmuka itu tidak
/// perlu ikut berubah.
abstract interface class SyncStatusStore {
  /// Jumlah terbaru, dikirim ulang setiap kali tabel langganan berubah.
  Stream<SyncCounts> watchSyncCounts();
}
