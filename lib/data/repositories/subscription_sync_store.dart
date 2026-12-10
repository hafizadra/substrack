import '../../domain/models/subscription.dart';
import '../api/subscription_dto.dart';
import '../database/sync_state.dart';

/// Pintu data khusus petugas sinkronisasi (tugas B.3.3, architecture.md
/// 7.4.3). Diterapkan `LocalSubscriptionRepository` di samping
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
