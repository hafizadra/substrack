import '../../domain/models/subscription.dart';
import '../api/subscription_dto.dart';
import '../database/sync_state.dart';

/// Pintu data khusus petugas sinkronisasi (tugas B.3.3 dan B.3.4,
/// architecture.md 7.4.3). Diterapkan `LocalSubscriptionRepository` di samping
/// `SubscriptionRepository`; ViewModel tidak pernah memakainya.
///
/// **Bandingkan lalu tulis (R7).** Setiap method `mark…`/`accept…`/
/// `overwrite…` membaca ulang baris dalam satu transaksi dan
/// membandingkannya dengan [PendingChange] yang dikirim. Bila pengguna
/// mengubah atau menghapus baris selama request berjalan, isi pengguna tidak
/// ditimpa dan baris tidak menjadi `synced`; yang disimpan hanya `remoteId`
/// dan `remoteVersion` dari server ([StoreWrite.applied] = `false`).
abstract interface class SubscriptionSyncStore {
  /// Baris `pendingCreate`, `pendingUpdate`, dan `pendingDelete` (termasuk
  /// tombstone), urut `id`. Baris `synced` dan `failed` tidak ikut.
  Future<List<PendingChange>> pendingChanges();

  /// Dipanggil sebelum POST: memasang [unconfirmedCreateVersion], supaya
  /// hapus selama atau setelah POST membuat tombstone. `false` bila baris
  /// sudah tidak ada (dihapus sebelum POST dimulai; tidak perlu dikirim).
  Future<bool> markCreateAttempted(PendingChange change);

  /// POST pasti belum terkirim (gagal membuka koneksi) dan [change] belum
  /// pernah dicoba sebelumnya: penanda dilepas lagi. Tombstone yang dibuat
  /// selama request itu dihapus langsung.
  Future<void> clearCreateAttempted(PendingChange change);

  /// POST 201/200 atau PUT 200: simpan isi [saved] dari server, `remoteId`,
  /// `remoteVersion`, lalu `synced`.
  Future<StoreWrite> markPushed(PendingChange change, SubscriptionDto saved);

  /// POST 200 dengan isi server yang beda dari isi lokal: isi lokal lebih
  /// baru. `remoteId`/`remoteVersion` disimpan, isi lokal tetap, baris
  /// menjadi `pendingUpdate` (tombstone tetap `pendingDelete`).
  Future<StoreWrite> markCreatedWithNewerLocal(
    PendingChange change,
    SubscriptionDto saved,
  );

  /// 409 dengan isi server sama: ambil `version` server, lalu `synced`.
  Future<StoreWrite> acceptServerVersion(
    PendingChange change,
    SubscriptionDto server,
  );

  /// 409 dengan isi beda (server menang): isi baris diganti [server], lalu
  /// [refresh] (rutinitas harian) dijalankan pada hasilnya dalam transaksi
  /// yang sama. Bila hasil [refresh] berbeda, baris menjadi `pendingUpdate`.
  ///
  /// Bila pengguna mengubah baris selama request berjalan, perubahan pengguna
  /// menang: hanya `version` server yang diambil (keputusan B.3.3).
  Future<StoreWrite> overwriteWithServer(
    PendingChange change,
    SubscriptionDto server, {
    required Subscription Function(Subscription) refresh,
  });

  /// DELETE dijawab 204 atau 404: tombstone dihapus.
  Future<void> removeTombstone(PendingChange change);

  /// PUT atau GET dijawab 404 (dihapus di perangkat lain): baris dihapus,
  /// juga bila sedang diubah pengguna (hapus menang, SY-7). Mengembalikan
  /// nama terakhir baris itu, atau `null` bila barisnya sudah tidak ada.
  Future<String?> removeDeletedRemotely(PendingChange change);

  /// 400 `VALIDATION`: `failed` dengan [message]. Tidak melakukan apa-apa
  /// bila pengguna sudah mengubah baris selama request berjalan.
  Future<StoreWrite> markFailed(PendingChange change, String message);

  /// Pull (tugas B.3.4, architecture.md 7.4.3): menggabungkan daftar
  /// lengkap [server] dengan data di HP dalam **satu transaksi**. Semua
  /// baris lokal dibaca ulang di dalam transaksi itu, jadi simpanan pengguna
  /// selama GET berjalan sudah terlihat (R7, SY-9).
  ///
  /// - Baris server yang belum ada di HP → ditambah dengan ID lokal baru,
  ///   `synced`.
  /// - Baris `synced` yang isinya beda → ditimpa, ID lokal tetap. Isi sama
  ///   tetapi version beda → hanya `remoteVersion`.
  /// - Baris `synced` yang tidak ada di [server] → dihapus (SY-16).
  /// - Baris `pending*` (termasuk tombstone) dan `failed` tidak disentuh.
  /// - Baris server yang tidak bisa disimpan dengan aman (kategori/katalog
  ///   tidak dikenal, `clientRef` sudah dipakai baris lain) dilewati.
  ///
  /// [refresh] (rutinitas harian) dijalankan pada setiap baris yang ditulis;
  /// bila hasilnya beda, baris menjadi `pendingUpdate`.
  ///
  /// Pemanggil wajib memastikan [server] utuh (tanpa `id`/`clientRef`
  /// ganda), karena daftar ini menentukan baris mana yang dihapus.
  Future<PullResult> applyServerList(
    List<SubscriptionDto> server, {
    required Subscription Function(Subscription) refresh,
  });
}

/// Hasil [SubscriptionSyncStore.applyServerList].
class PullResult {
  const PullResult({
    this.added = 0,
    this.updated = 0,
    this.versionOnly = 0,
    this.removed = 0,
    this.untouched = 0,
    this.skipped = 0,
    this.refreshed = 0,
  });

  /// Baris server baru di HP.
  final int added;

  /// Baris `synced` yang isinya ditimpa isi server.
  final int updated;

  /// Isi sama, hanya `remoteVersion` yang diperbarui.
  final int versionOnly;

  /// Baris `synced` yang hilang dari daftar server, dihapus dari HP.
  final int removed;

  /// Baris `pending*`/`failed` yang dibiarkan (push yang menanganinya).
  final int untouched;

  /// Baris server yang dilewati karena tidak bisa disimpan dengan aman.
  final int skipped;

  /// Baris yang ditulis pull lalu diubah rutinitas harian (sekarang
  /// `pendingUpdate`).
  final int refreshed;

  /// `true` bila isi langganan di HP berubah (pengingat perlu dijadwalkan
  /// ulang).
  bool get changedContent => added + updated + removed > 0;

  @override
  String toString() =>
      'PullResult(added: $added, updated: $updated, versionOnly: '
      '$versionOnly, removed: $removed, untouched: $untouched, skipped: '
      '$skipped, refreshed: $refreshed)';
}

/// Satu baris antrean kirim, seperti saat dibaca dari database.
class PendingChange {
  const PendingChange({
    required this.localId,
    required this.syncState,
    required this.content,
    required this.createAttempted,
  });

  final int localId;
  final SyncState syncState;

  /// Isi baris sebagai DTO. `version` = `remoteVersion` sungguhan atau
  /// `null`; [unconfirmedCreateVersion] tidak pernah ada di sini.
  final SubscriptionDto content;

  /// `true` bila POST baris ini sudah pernah dikirim tanpa jawaban
  /// (penanda [unconfirmedCreateVersion]).
  final bool createAttempted;

  @override
  String toString() =>
      'PendingChange($localId, ${syncState.name}, '
      'remoteId: ${content.remoteId}, createAttempted: $createAttempted)';
}

/// Hasil penulisan petugas sinkronisasi.
class StoreWrite {
  const StoreWrite({
    required this.applied,
    this.current,
    this.routineChanged = false,
  });

  /// Baris sudah tidak ada.
  static const rowGone = StoreWrite(applied: false);

  /// `true` = hasil server ditulis. `false` = baris berubah selama request
  /// (isi pengguna dipertahankan) atau sudah tidak ada.
  final bool applied;

  /// Keadaan baris setelah ditulis bila masih perlu dikirim (`pending*`);
  /// `null` bila `synced`, `failed`, atau sudah tidak ada.
  final PendingChange? current;

  /// Hanya untuk [SubscriptionSyncStore.overwriteWithServer]: rutinitas
  /// harian mengubah isi server, baris menjadi `pendingUpdate`.
  final bool routineChanged;
}
