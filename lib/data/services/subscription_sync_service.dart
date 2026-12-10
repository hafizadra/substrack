import 'dart:async';
import 'dart:developer';

import '../../domain/date_only.dart';
import '../../domain/logic/billing_date_calculator.dart';
import '../../domain/logic/trial_resolver.dart';
import '../../domain/models/subscription.dart';
import '../api/subscription_api.dart';
import '../api/subscription_api_failure.dart';
import '../api/subscription_dto.dart';
import '../database/sync_state.dart';
import '../repositories/subscription_sync_store.dart';
import 'subscription_maintenance_service.dart';
import 'sync_content.dart';
import 'token_storage.dart';

/// Petugas sinkronisasi langganan, bagian kirim antrean (*push*; tugas
/// B.3.3, architecture.md 7.4.3–7.4.4). Pull menyusul di B.3.4, pemicu
/// otomatis di B.3.5.
///
/// - Hanya satu putaran berjalan pada satu waktu. [sync] yang dipanggil saat
///   putaran berjalan menandai "ulangi sekali lagi" dan menunggu putaran
///   yang sama; panggilan tambahan tidak ditumpuk.
/// - Server tidak terjangkau, 5xx, jawaban di luar kontrak, atau 401
///   menghentikan putaran tanpa mengubah baris yang belum diproses.
/// - 400 hanya menandai baris itu `failed`; baris lain tetap dikirim (SY-8).
/// - Pengingat dijadwalkan ulang sekali di akhir putaran bila isi baris
///   berubah karena server (BR-11).
class SubscriptionSyncService {
  /// [clock] memberi waktu lokal sekarang (untuk rutinitas harian setelah
  /// server menang); test mengisinya dengan waktu tetap.
  SubscriptionSyncService({
    required this._store,
    required this._api,
    required this._maintenance,
    required this._tokenStorage,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final SubscriptionSyncStore _store;
  final SubscriptionApi _api;
  final SubscriptionMaintenanceService _maintenance;
  final TokenStorage _tokenStorage;
  final DateTime Function() _clock;

  final _notices = StreamController<SyncNotice>.broadcast();
  Future<SyncReport>? _running;
  bool _rerun = false;

  /// Pemberitahuan untuk pengguna ("… diperbarui/dihapus dari perangkat
  /// lain"). SnackBar di semua layar dipasang di B.3.5.
  Stream<SyncNotice> get notices => _notices.stream;

  /// `true` selama putaran berjalan.
  bool get isRunning => _running != null;

  /// Menjalankan satu putaran push, atau bergabung dengan putaran yang
  /// sedang berjalan (lalu putaran itu diulang sekali setelah selesai).
  Future<SyncReport> sync() {
    final running = _running;
    if (running != null) {
      _rerun = true;
      return running;
    }
    final started = _runRounds();
    _running = started;
    return started;
  }

  Future<void> dispose() => _notices.close();

  Future<SyncReport> _runRounds() async {
    try {
      var report = await _round();
      while (_rerun && report.stoppedBy == null) {
        _rerun = false;
        report = report.merge(await _round());
      }
      return report;
    } finally {
      _rerun = false;
      _running = null;
    }
  }

  Future<SyncReport> _round() async {
    if (await _tokenStorage.read() == null) {
      return const SyncReport(stoppedBy: SyncStop.notSignedIn);
    }
    final round = _Round();
    SyncStop? stop;
    for (final change in await _store.pendingChanges()) {
      try {
        await _push(change, round);
      } on SubscriptionApiFailure catch (failure) {
        stop = _stopFor(failure);
        log(
          'Putaran berhenti di langganan id ${change.localId}: $failure',
          name: _logName,
        );
        break;
      }
    }
    if (round.remindersDirty) await _maintenance.rescheduleAll();
    return SyncReport(
      pushed: round.pushed,
      failed: round.failed,
      updatedElsewhere: round.updatedElsewhere,
      deletedElsewhere: round.deletedElsewhere,
      stoppedBy: stop,
    );
  }

  Future<void> _push(PendingChange change, _Round round) =>
      switch (change.syncState) {
        SyncState.pendingCreate => _create(change, round),
        SyncState.pendingUpdate => _update(change, round),
        SyncState.pendingDelete when change.content.remoteId != null => _delete(
          change,
          round,
        ),
        // Tombstone tanpa remoteId: POST sebelumnya mungkin tersimpan.
        SyncState.pendingDelete => _createThenDelete(change, round),
        SyncState.synced || SyncState.failed => throw StateError(
          'Baris $change bukan antrean kirim',
        ),
      };

  Future<void> _create(PendingChange change, _Round round) async {
    if (!await _store.markCreateAttempted(change)) return;
    final ({SubscriptionDto subscription, bool created}) result;
    try {
      result = await _api.create(change.content);
    } on RemoteUnreachable catch (failure) {
      if (failure.requestNotSent) await _store.clearCreateAttempted(change);
      rethrow;
    } on RemoteRejected catch (failure) {
      await _markFailed(change, failure, round);
      return;
    }
    final saved = result.subscription;
    // 201: server menyimpan isi request (setelah dinormalisasi). 200: isi
    // server dari POST sebelumnya; bila beda, isi lokal yang lebih baru.
    if (!result.created && !hasSameContent(change.content, saved)) {
      final write = await _store.markCreatedWithNewerLocal(change, saved);
      round.pushed++;
      await _continueWith(write.current, round, sendUpdate: true);
      return;
    }
    final write = await _store.markPushed(change, saved);
    round.pushed++;
    if (write.applied) {
      round.remindersDirty |= !hasSameContent(
        change.content,
        saved,
        exact: true,
      );
    } else {
      _logKeptLocal(change, 'POST');
      await _continueWith(write.current, round, sendUpdate: false);
    }
  }

  Future<void> _update(PendingChange change, _Round round) async {
    final SubscriptionDto saved;
    try {
      saved = await _api.update(change.content);
    } on RemoteConflict {
      await _resolveConflict(change, round);
      return;
    } on RemoteNotFound {
      await _deletedElsewhere(change, round);
      return;
    } on RemoteRejected catch (failure) {
      await _markFailed(change, failure, round);
      return;
    }
    final write = await _store.markPushed(change, saved);
    round.pushed++;
    if (write.applied) {
      round.remindersDirty |= !hasSameContent(
        change.content,
        saved,
        exact: true,
      );
    } else {
      // Dikirim lagi dengan version baru di putaran berikutnya.
      _logKeptLocal(change, 'PUT');
      await _continueWith(write.current, round, sendUpdate: false);
    }
  }

  Future<void> _delete(PendingChange change, _Round round) async {
    final remoteId = change.content.remoteId;
    if (remoteId == null) throw StateError('DELETE tanpa remoteId: $change');
    try {
      await _api.delete(remoteId);
    } on RemoteNotFound {
      // Memang sudah tidak ada di server.
    }
    await _store.removeTombstone(change);
    round.pushed++;
  }

  /// Tombstone yang POST-nya dulu tidak terjawab: POST ulang dengan
  /// `clientRef` yang sama untuk mendapat `remoteId` (server menjawab 200
  /// bila sudah tersimpan, 201 bila belum), lalu DELETE.
  Future<void> _createThenDelete(PendingChange change, _Round round) async {
    final ({SubscriptionDto subscription, bool created}) result;
    try {
      result = await _api.create(change.content);
    } on RemoteRejected catch (failure) {
      // Server memeriksa aturan sebelum clientRef, jadi 400 tidak
      // menjelaskan apakah baris ini tersimpan. Kasus langka; tombstone
      // dibuang supaya tidak tertahan selamanya.
      log(
        'Tombstone id ${change.localId} ditolak saat POST ulang ($failure); '
        'dihapus dari HP',
        name: _logName,
      );
      await _store.removeTombstone(change);
      return;
    }
    final write = await _store.markCreatedWithNewerLocal(
      change,
      result.subscription,
    );
    await _continueWith(write.current, round, sendUpdate: false);
  }

  /// 409 (architecture.md 7.4.4): baca isi server, lalu isi sama → ambil
  /// version; isi beda → server menang. Tidak ada PUT ulang di putaran ini,
  /// jadi paling banyak satu 409 per baris per putaran.
  Future<void> _resolveConflict(PendingChange change, _Round round) async {
    final remoteId = change.content.remoteId;
    if (remoteId == null) throw StateError('409 tanpa remoteId: $change');
    final SubscriptionDto server;
    try {
      server = await _api.fetchOne(remoteId);
    } on RemoteNotFound {
      await _deletedElsewhere(change, round);
      return;
    }
    if (hasSameContent(change.content, server)) {
      // SY-5: rutinitas harian di dua HP menghasilkan isi yang sama.
      final write = await _store.acceptServerVersion(change, server);
      if (!write.applied) _logKeptLocal(change, '409 isi sama');
      round.pushed++;
      return;
    }
    final write = await _store.overwriteWithServer(
      change,
      server,
      refresh: _dailyRoutine,
    );
    if (!write.applied) {
      _logKeptLocal(change, '409 isi beda');
      return;
    }
    // SY-6: isi server dipakai, isi lokal dibuang (dicatat untuk debug).
    log(
      'Langganan id ${change.localId} diganti isi server (version '
      '${server.version}); isi lokal yang dibuang: ${change.content}'
      '${write.routineChanged ? '; rutinitas harian mengubahnya lagi' : ''}',
      name: _logName,
    );
    round.updatedElsewhere++;
    round.remindersDirty = true;
    _notify(SyncUpdatedElsewhere(server.name));
  }

  /// SY-7: dihapus di perangkat lain → hapus menang, juga bila baris sedang
  /// diubah di HP ini.
  Future<void> _deletedElsewhere(PendingChange change, _Round round) async {
    final name = await _store.removeDeletedRemotely(change);
    if (name == null) return;
    round.deletedElsewhere++;
    round.remindersDirty = true;
    _notify(SyncDeletedElsewhere(name));
  }

  Future<void> _markFailed(
    PendingChange change,
    RemoteRejected failure,
    _Round round,
  ) async {
    final message = failure.fieldErrors.isEmpty
        ? (failure.detail ?? 'Ditolak server')
        : failure.fieldErrors.entries
              .map((e) => '${e.key}: ${e.value}')
              .join('; ');
    final write = await _store.markFailed(change, message);
    if (write.applied) {
      round.failed++;
      log(
        'Langganan id ${change.localId} ditolak server: $message',
        name: _logName,
      );
    }
  }

  /// Lanjutan langsung untuk baris yang masih pending setelah ditulis:
  /// tombstone yang baru mendapat `remoteId` di-DELETE sekarang; bila
  /// [sendUpdate], `pendingUpdate` dari POST 200 langsung di-PUT.
  Future<void> _continueWith(
    PendingChange? current,
    _Round round, {
    required bool sendUpdate,
  }) async {
    if (current == null) return;
    if (current.syncState == SyncState.pendingDelete &&
        current.content.remoteId != null) {
      await _delete(current, round);
    } else if (sendUpdate && current.syncState == SyncState.pendingUpdate) {
      await _update(current, round);
    }
  }

  /// Rutinitas harian (BR-06 lalu BR-03) untuk baris yang baru diganti isi
  /// server. Data rusak dilewati seperti di `SubscriptionMaintenanceService`.
  Subscription _dailyRoutine(Subscription subscription) {
    final today = dateOnly(_clock());
    try {
      return BillingDateCalculator.rollForward(
        TrialResolver.convertIfEnded(subscription, today: today),
        today: today,
      );
    } on ArgumentError catch (error) {
      log(
        'Rutinitas harian dilewati untuk langganan id ${subscription.id}: '
        'data tidak valid',
        name: _logName,
        error: error,
      );
      return subscription;
    }
  }

  void _logKeptLocal(PendingChange change, String step) => log(
    'Langganan id ${change.localId} diubah pengguna selama $step; '
    'perubahan pengguna dipertahankan dan dikirim di putaran berikutnya',
    name: _logName,
  );

  void _notify(SyncNotice notice) {
    if (!_notices.isClosed) _notices.add(notice);
  }

  static SyncStop _stopFor(SubscriptionApiFailure failure) => switch (failure) {
    RemoteUnreachable() => SyncStop.unreachable,
    RemoteServerError() => SyncStop.serverError,
    RemoteSessionExpired() => SyncStop.sessionExpired,
    // 404/409/400 di luar tempat yang menanganinya, atau jawaban di luar
    // kontrak (misalnya alamat salah): baris lain kemungkinan gagal juga.
    RemoteNotFound() ||
    RemoteConflict() ||
    RemoteRejected() ||
    RemoteUnexpected() => SyncStop.unexpected,
  };

  static const _logName = 'SubscriptionSync';
}

/// Penghitung satu putaran.
class _Round {
  int pushed = 0;
  int failed = 0;
  int updatedElsewhere = 0;
  int deletedElsewhere = 0;
  bool remindersDirty = false;
}

/// Alasan putaran berhenti sebelum semua antrean diproses.
enum SyncStop {
  /// Belum masuk: tidak ada request yang dikirim.
  notSignedIn,

  /// Offline, server mati, atau timeout.
  unreachable,

  /// 5xx.
  serverError,

  /// 401: `AuthSessionNotifier` mengeluarkan pengguna; antrean tetap utuh.
  sessionExpired,

  /// Jawaban di luar kontrak.
  unexpected,
}

/// Ringkasan putaran sinkronisasi (gabungan bila putaran diulang).
class SyncReport {
  const SyncReport({
    this.pushed = 0,
    this.failed = 0,
    this.updatedElsewhere = 0,
    this.deletedElsewhere = 0,
    this.stoppedBy,
  });

  /// Perubahan yang sampai ke server (POST, PUT, DELETE, atau 409 isi sama).
  final int pushed;

  /// Langganan yang ditolak server (400) di putaran ini.
  final int failed;

  /// 409 isi beda: isi server dipakai.
  final int updatedElsewhere;

  /// Dihapus di perangkat lain.
  final int deletedElsewhere;

  /// `null` = semua antrean diproses.
  final SyncStop? stoppedBy;

  SyncReport merge(SyncReport next) => SyncReport(
    pushed: pushed + next.pushed,
    failed: failed + next.failed,
    updatedElsewhere: updatedElsewhere + next.updatedElsewhere,
    deletedElsewhere: deletedElsewhere + next.deletedElsewhere,
    stoppedBy: next.stoppedBy,
  );

  @override
  String toString() =>
      'SyncReport(pushed: $pushed, failed: $failed, updatedElsewhere: '
      '$updatedElsewhere, deletedElsewhere: $deletedElsewhere, '
      'stoppedBy: ${stoppedBy?.name})';
}

/// Pemberitahuan dari putaran sinkronisasi untuk pengguna.
sealed class SyncNotice {
  const SyncNotice(this.name);

  /// Nama langganan yang terkena.
  final String name;

  /// Teks untuk pengguna (architecture.md 7.4.4).
  String get message;
}

/// SY-6: isi dari server menggantikan isi di HP ini.
final class SyncUpdatedElsewhere extends SyncNotice {
  const SyncUpdatedElsewhere(super.name);

  @override
  String get message => '$name diperbarui dari perangkat lain.';
}

/// SY-7: langganan sudah dihapus di perangkat lain.
final class SyncDeletedElsewhere extends SyncNotice {
  const SyncDeletedElsewhere(super.name);

  @override
  String get message => '$name sudah dihapus di perangkat lain.';
}
