import 'dart:developer';

import 'package:drift/drift.dart';

import '../../domain/models/subscription.dart';
import '../api/subscription_dto.dart';
import '../database/app_database.dart';
import '../database/client_ref.dart';
import '../database/sync_state.dart';
import '../services/sync_content.dart';
import 'local_account_data_store.dart';
import 'subscription_repository.dart';
import 'subscription_sync_store.dart';
import 'sync_status_store.dart';

/// [SubscriptionRepository] tahap 1: data disimpan di Drift (offline).
///
/// Konversi baris Drift ↔ model domain hanya terjadi di file ini:
/// - tanggal tagihan/trial: teks `YYYY-MM-DD` ↔ `DateTime.utc(y, m, d)`;
/// - enum: sudah diubah otomatis oleh kolom `textEnum`;
/// - `createdAt`/`updatedAt`: Drift menyimpan detik Unix dan membacanya
///   sebagai waktu lokal, jadi waktu dari [clock] dipotong ke detik lebih dulu.
///
/// Setiap perubahan juga menandai status sinkron baris (B.3.1,
/// architecture.md 7.4.2). Model domain tidak tahu soal ini:
/// - `add` → `pendingCreate` dengan `clientRef` baru;
/// - `update` → `pendingUpdate`, kecuali baris yang belum pernah terkirim
///   tetap `pendingCreate`; baris `failed` kembali pending;
/// - `delete` baris yang sudah punya `remoteId`, atau yang POST-nya sudah
///   dikirim tanpa jawaban ([unconfirmedCreateVersion], B.3.3) →
///   *tombstone* (`pendingDelete`), supaya penghapusan sampai ke server
///   walaupun sedang offline. Baris yang belum pernah dikirim langsung
///   dihapus.
/// Tombstone tidak pernah dikembalikan `watchAll` dan `getById`, dan tidak
/// bisa diubah lagi (diperlakukan seperti id yang tidak ada).
///
/// Juga menerapkan [SubscriptionSyncStore] untuk petugas sinkronisasi
/// (B.3.3 push, B.3.4 pull); lihat dokumentasi antarmuka itu untuk aturan
/// R7.
///
/// [SyncStatusStore] (B.3.5) memberi jumlah perubahan belum terkirim dan
/// yang gagal untuk bagian Akun.
///
/// [LocalAccountDataStore] (B.3.6) menghitung perubahan yang akan hilang dan
/// menghapus semua langganan saat Keluar atau ganti akun.
class LocalSubscriptionRepository
    implements
        SubscriptionRepository,
        SubscriptionSyncStore,
        SyncStatusStore,
        LocalAccountDataStore {
  /// [clock] memberi waktu sekarang; test mengisinya dengan waktu tetap.
  LocalSubscriptionRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  @override
  Stream<List<Subscription>> watchAll() {
    final query = _db.select(_db.subscriptions)
      ..where(_isVisible)
      ..orderBy([
        (s) => OrderingTerm.asc(s.nextPaymentDate),
        (s) => OrderingTerm.asc(s.id),
      ]);
    return query.watch().map((rows) => rows.map(_toModel).toList());
  }

  @override
  Future<Subscription?> getById(int id) async {
    final row = await _findRow(id);
    return row == null ? null : _toModel(row);
  }

  @override
  Future<Subscription> add(Subscription subscription) async {
    if (subscription.id != null) {
      throw ArgumentError.value(
        subscription.id,
        'subscription.id',
        'Langganan baru belum boleh punya id',
      );
    }
    final now = _truncateToSeconds(_clock());
    final saved = subscription.copyWith(createdAt: now, updatedAt: now);
    final id = await _db
        .into(_db.subscriptions)
        .insert(
          _toCompanion(saved).copyWith(
            createdAt: Value(now),
            clientRef: Value(generateClientRef()),
            syncState: const Value(SyncState.pendingCreate),
          ),
        );
    return saved.copyWith(id: () => id);
  }

  @override
  Future<Subscription> update(Subscription subscription) {
    final id = subscription.id;
    if (id == null) {
      throw StateError('Langganan yang belum disimpan tidak bisa diubah');
    }
    // Transaksi: baca createdAt lama dan tulis perubahan sebagai satu langkah.
    return _db.transaction(() async {
      final existing = await _findRow(id);
      if (existing == null) {
        throw StateError('Langganan dengan id $id tidak ada');
      }
      final saved = subscription.copyWith(
        createdAt: existing.createdAt,
        updatedAt: _truncateToSeconds(_clock()),
      );
      // createdAt, remoteId, clientRef, dan remoteVersion tidak ada di
      // companion (Value.absent), jadi nilai lamanya tidak tertimpa.
      await (_db.update(
        _db.subscriptions,
      )..where((s) => s.id.equals(id))).write(
        _toCompanion(saved).copyWith(
          syncState: Value(_syncStateAfterEdit(existing)),
          syncError: const Value(null),
        ),
      );
      return saved;
    });
  }

  @override
  Future<void> delete(int id) {
    // Transaksi: keputusan hapus langsung atau tombstone memakai isi baris
    // yang sama dengan yang ditulis.
    return _db.transaction(() async {
      final existing = await _findRow(id);
      if (existing == null) return;
      final byId = _db.subscriptions.id.equals(id);
      // Baris yang POST-nya mungkin sudah tersimpan di server tetap menjadi
      // tombstone, supaya petugas sinkronisasi bisa menghapusnya di server.
      final maybeOnServer =
          existing.remoteId != null ||
          existing.remoteVersion == unconfirmedCreateVersion;
      if (!maybeOnServer) {
        await (_db.delete(_db.subscriptions)..where((_) => byId)).go();
      } else {
        await (_db.update(_db.subscriptions)..where((_) => byId)).write(
          const SubscriptionsCompanion(
            syncState: Value(SyncState.pendingDelete),
            syncError: Value(null),
          ),
        );
      }
    });
  }

  // ---------------------------------------------------------------------
  // SyncStatusStore (B.3.5)
  // ---------------------------------------------------------------------

  @override
  Stream<SyncCounts> watchSyncCounts() {
    final query = _db.select(_db.subscriptions)
      ..where((s) => s.syncState.equalsValue(SyncState.synced).not());
    return query
        .watch()
        .map(
          (rows) => SyncCounts(
            pending: rows
                .where((row) => _pendingStates.contains(row.syncState))
                .length,
            failed: rows
                .where((row) => row.syncState == SyncState.failed)
                .length,
          ),
        )
        .distinct();
  }

  // ---------------------------------------------------------------------
  // LocalAccountDataStore (B.3.6)
  // ---------------------------------------------------------------------

  @override
  Future<int> unsentCount() async {
    final count = _db.subscriptions.id.count();
    final query = _db.selectOnly(_db.subscriptions)
      ..addColumns([count])
      ..where(_db.subscriptions.syncState.equalsValue(SyncState.synced).not());
    return (await query.getSingle()).read(count) ?? 0;
  }

  @override
  Future<void> deleteAllSubscriptions() => _db.transaction(() async {
    await _db.delete(_db.subscriptions).go();
  });

  // ---------------------------------------------------------------------
  // SubscriptionSyncStore (B.3.3)
  // ---------------------------------------------------------------------

  @override
  Future<List<PendingChange>> pendingChanges() async {
    final rows =
        await (_db.select(_db.subscriptions)
              ..where((s) => s.syncState.isInValues(_pendingStates))
              ..orderBy([(s) => OrderingTerm.asc(s.id)]))
            .get();
    return [for (final row in rows) ?_pendingOf(row)];
  }

  @override
  Future<bool> markCreateAttempted(PendingChange change) {
    return _db.transaction(() async {
      final row = await _rawRow(change.localId);
      if (row == null) return false;
      if (row.remoteId == null && row.remoteVersion == null) {
        await _write(
          row.id,
          const SubscriptionsCompanion(
            remoteVersion: Value(unconfirmedCreateVersion),
          ),
        );
      }
      return true;
    });
  }

  @override
  Future<void> clearCreateAttempted(PendingChange change) {
    // Penanda dari percobaan sebelumnya tetap dipasang: POST waktu itu
    // mungkin sudah sampai.
    if (change.createAttempted) return Future.value();
    return _db.transaction(() async {
      final row = await _rawRow(change.localId);
      if (row == null ||
          row.remoteId != null ||
          row.remoteVersion != unconfirmedCreateVersion) {
        return;
      }
      if (row.syncState == SyncState.pendingDelete) {
        // Dihapus pengguna selama POST yang ternyata tidak terkirim.
        await _deleteRow(row.id);
      } else {
        await _write(
          row.id,
          const SubscriptionsCompanion(remoteVersion: Value(null)),
        );
      }
    });
  }

  @override
  Future<StoreWrite> markPushed(PendingChange change, SubscriptionDto saved) {
    return _db.transaction(() async {
      final row = await _rawRow(change.localId);
      if (row == null) return StoreWrite.rowGone;
      if (!_unchanged(row, change)) {
        return _keepLocal(row, saved.remoteId, saved.version);
      }
      await _write(row.id, _serverContent(saved));
      return const StoreWrite(applied: true);
    });
  }

  @override
  Future<StoreWrite> markCreatedWithNewerLocal(
    PendingChange change,
    SubscriptionDto saved,
  ) {
    return _db.transaction(() async {
      final row = await _rawRow(change.localId);
      if (row == null) return StoreWrite.rowGone;
      final kept = await _keepLocal(row, saved.remoteId, saved.version);
      return StoreWrite(applied: true, current: kept.current);
    });
  }

  @override
  Future<StoreWrite> acceptServerVersion(
    PendingChange change,
    SubscriptionDto server,
  ) {
    return _db.transaction(() async {
      final row = await _rawRow(change.localId);
      if (row == null) return StoreWrite.rowGone;
      if (!_unchanged(row, change)) {
        return _keepLocal(row, row.remoteId, server.version);
      }
      await _write(
        row.id,
        SubscriptionsCompanion(
          remoteVersion: Value(server.version),
          syncState: const Value(SyncState.synced),
          syncError: const Value(null),
        ),
      );
      return const StoreWrite(applied: true);
    });
  }

  @override
  Future<StoreWrite> overwriteWithServer(
    PendingChange change,
    SubscriptionDto server, {
    required Subscription Function(Subscription) refresh,
  }) {
    return _db.transaction(() async {
      final row = await _rawRow(change.localId);
      if (row == null) return StoreWrite.rowGone;
      if (!_unchanged(row, change)) {
        // Perubahan pengguna selama request menang (keputusan B.3.3).
        return _keepLocal(row, row.remoteId, server.version);
      }
      final now = _truncateToSeconds(_clock());
      await _write(
        row.id,
        _serverContent(server).copyWith(updatedAt: Value(now)),
      );
      final overwritten = await _rawRow(row.id);
      if (overwritten == null) throw StateError('Baris ${row.id} hilang');
      final model = _toModel(overwritten);
      final refreshed = refresh(model);
      if (refreshed == model) return const StoreWrite(applied: true);
      await _write(
        row.id,
        _toCompanion(refreshed.copyWith(updatedAt: now))
            .copyWith(syncState: const Value(SyncState.pendingUpdate)),
      );
      final after = await _rawRow(row.id);
      return StoreWrite(
        applied: true,
        routineChanged: true,
        current: after == null ? null : _pendingOf(after),
      );
    });
  }

  @override
  Future<void> removeTombstone(PendingChange change) async {
    await (_db.delete(_db.subscriptions)..where(
          (s) =>
              s.id.equals(change.localId) &
              s.syncState.equalsValue(SyncState.pendingDelete),
        ))
        .go();
  }

  @override
  Future<String?> removeDeletedRemotely(PendingChange change) {
    return _db.transaction(() async {
      final row = await _rawRow(change.localId);
      if (row == null) return null;
      await _deleteRow(row.id);
      return row.name;
    });
  }

  @override
  Future<StoreWrite> markFailed(PendingChange change, String message) {
    return _db.transaction(() async {
      final row = await _rawRow(change.localId);
      if (row == null) return StoreWrite.rowGone;
      if (!_unchanged(row, change)) {
        // Pengguna sudah mengubahnya; dicoba lagi di putaran berikutnya.
        return StoreWrite(applied: false, current: _pendingOf(row));
      }
      await _write(
        row.id,
        SubscriptionsCompanion(
          syncState: const Value(SyncState.failed),
          syncError: Value(message),
        ),
      );
      return const StoreWrite(applied: true);
    });
  }

  // ---------------------------------------------------------------------
  // Pull (B.3.4)
  // ---------------------------------------------------------------------

  @override
  Future<PullResult> applyServerList(
    List<SubscriptionDto> server, {
    required Subscription Function(Subscription) refresh,
  }) {
    // Satu transaksi: semua baris dibaca dan ditulis sebagai satu langkah.
    // Simpanan pengguna menunggu transaksi selesai (atau sudah terlihat di
    // dalamnya), dan error di tengah membatalkan semuanya, jadi tidak ada
    // keadaan "setengah digabung".
    return _db.transaction(() async {
      final rows = await _db.select(_db.subscriptions).get();
      final byRemoteId = {for (final row in rows) ?row.remoteId: row};
      final byClientRef = {for (final row in rows) row.clientRef: row};
      final categoryIds = {
        for (final c in await _db.select(_db.categories).get()) c.id,
      };
      final catalogIds = {
        for (final c in await _db.select(_db.catalogServices).get()) c.id,
      };
      bool knownReferences(SubscriptionDto dto) =>
          (dto.categoryId == null || categoryIds.contains(dto.categoryId)) &&
          (dto.catalogServiceId == null ||
              catalogIds.contains(dto.catalogServiceId));

      final now = _truncateToSeconds(_clock());
      final serverIds = <int>{};
      final deleted = <int>{};
      var added = 0;
      var updated = 0;
      var versionOnly = 0;
      var removed = 0;
      var untouched = 0;
      var skipped = 0;
      var refreshed = 0;

      for (final dto in server) {
        final remoteId = dto.remoteId;
        if (remoteId == null) {
          throw ArgumentError.value(dto, 'server', 'Baris server tanpa id');
        }
        serverIds.add(remoteId);
        var local = byRemoteId[remoteId];
        if (local != null && local.clientRef != dto.clientRef) {
          // id server dipakai ulang untuk langganan lain (database server
          // dibuat ulang): baris lokal itu sudah tidak ada di server.
          if (local.syncState != SyncState.synced) {
            _logPull(
              'Baris server $remoteId dilewati: id yang sama dipakai '
              'langganan lokal id ${local.id} yang belum terkirim',
            );
            skipped++;
            continue;
          }
          await _deleteRow(local.id);
          deleted.add(local.id);
          removed++;
          local = null;
        }

        if (local == null) {
          final sameRef = byClientRef[dto.clientRef];
          if (sameRef != null && !deleted.contains(sameRef.id)) {
            // Misalnya baris `failed` yang POST-nya dulu sempat tersimpan.
            // Indeks unik clientRef akan menolak INSERT; push yang
            // menyelesaikannya.
            _logPull(
              'Baris server $remoteId dilewati: clientRef sudah dipakai '
              'langganan lokal id ${sameRef.id} (${sameRef.syncState.name})',
            );
            skipped++;
            continue;
          }
          if (!knownReferences(dto)) {
            _logUnknownReferences(dto);
            skipped++;
            continue;
          }
          final id = await _db
              .into(_db.subscriptions)
              .insert(
                dto.toCompanion().copyWith(
                  createdAt: Value(now),
                  updatedAt: Value(now),
                  syncState: const Value(SyncState.synced),
                ),
              );
          added++;
          if (await _refreshPulled(id, now, refresh)) refreshed++;
          continue;
        }

        if (local.syncState != SyncState.synced) {
          // pending* (termasuk tombstone) dan failed: perubahan di HP yang
          // belum terkirim tidak ditimpa (SY-9).
          untouched++;
          continue;
        }
        if (hasSameContent(_contentOf(local), dto, exact: true)) {
          if (local.remoteVersion != dto.version) {
            await _write(
              local.id,
              SubscriptionsCompanion(remoteVersion: Value(dto.version)),
            );
            versionOnly++;
          }
          continue;
        }
        if (!knownReferences(dto)) {
          _logUnknownReferences(dto);
          skipped++;
          continue;
        }
        // ID lokal tetap, jadi ID notifikasinya juga tetap (R5).
        await _write(
          local.id,
          _serverContent(dto).copyWith(updatedAt: Value(now)),
        );
        updated++;
        if (await _refreshPulled(local.id, now, refresh)) refreshed++;
      }

      // Baris synced yang tidak ada lagi di server: dihapus di perangkat
      // lain, atau database server dikosongkan (SY-16, 7.4.7).
      for (final row in rows) {
        if (row.syncState != SyncState.synced || deleted.contains(row.id)) {
          continue;
        }
        final remoteId = row.remoteId;
        if (remoteId == null || serverIds.contains(remoteId)) continue;
        await _deleteRow(row.id);
        removed++;
      }

      return PullResult(
        added: added,
        updated: updated,
        versionOnly: versionOnly,
        removed: removed,
        untouched: untouched,
        skipped: skipped,
        refreshed: refreshed,
      );
    });
  }

  /// Rutinitas harian [refresh] untuk baris [id] yang baru ditulis pull.
  /// `true` bila hasilnya beda; baris lalu menjadi `pendingUpdate`.
  Future<bool> _refreshPulled(
    int id,
    DateTime now,
    Subscription Function(Subscription) refresh,
  ) async {
    final row = await _rawRow(id);
    if (row == null) throw StateError('Baris $id hilang');
    final model = _toModel(row);
    final refreshed = refresh(model);
    if (refreshed == model) return false;
    await _write(
      id,
      _toCompanion(refreshed.copyWith(updatedAt: now))
          .copyWith(syncState: const Value(SyncState.pendingUpdate)),
    );
    return true;
  }

  void _logUnknownReferences(SubscriptionDto dto) => _logPull(
    'Baris server ${dto.remoteId} dilewati: kategori ${dto.categoryId} atau '
    'katalog ${dto.catalogServiceId} tidak dikenal di HP ini',
  );

  void _logPull(String message) => log(message, name: 'SubscriptionSync');

  static const _pendingStates = [
    SyncState.pendingCreate,
    SyncState.pendingUpdate,
    SyncState.pendingDelete,
  ];

  /// Isi dari server: kolom data, `remoteId`, `remoteVersion`, lalu
  /// `synced`. `clientRef` tidak ditulis ulang (sama dengan milik baris).
  SubscriptionsCompanion _serverContent(SubscriptionDto server) =>
      server.toCompanion().copyWith(
        clientRef: const Value.absent(),
        syncState: const Value(SyncState.synced),
        syncError: const Value(null),
      );

  /// Baris berubah selama request: isi pengguna tetap, hanya `remoteId` dan
  /// `remoteVersion` server yang disimpan. Baris tetap perlu dikirim:
  /// `pendingUpdate`, atau tetap `pendingDelete` bila sudah dihapus.
  Future<StoreWrite> _keepLocal(
    SubscriptionRow row,
    int? remoteId,
    int? remoteVersion,
  ) async {
    await _write(
      row.id,
      SubscriptionsCompanion(
        remoteId: Value(remoteId),
        remoteVersion: Value(remoteVersion),
        syncState: Value(
          row.syncState == SyncState.pendingDelete
              ? SyncState.pendingDelete
              : SyncState.pendingUpdate,
        ),
      ),
    );
    final after = await _rawRow(row.id);
    return StoreWrite(
      applied: false,
      current: after == null ? null : _pendingOf(after),
    );
  }

  /// `true` bila baris masih persis seperti saat [change] dibaca: kolom
  /// data, `remoteId`, `clientRef`, `version`, dan `syncState`. Tidak
  /// memakai `updatedAt`, karena disimpan per detik dan dua simpanan dalam
  /// detik yang sama tidak bisa dibedakan.
  bool _unchanged(SubscriptionRow row, PendingChange change) =>
      row.syncState == change.syncState && _contentOf(row) == change.content;

  /// Baris apa adanya, termasuk tombstone.
  Future<SubscriptionRow?> _rawRow(int id) => (_db.select(
    _db.subscriptions,
  )..where((s) => s.id.equals(id))).getSingleOrNull();

  Future<void> _write(int id, SubscriptionsCompanion values) => (_db.update(
    _db.subscriptions,
  )..where((s) => s.id.equals(id))).write(values);

  Future<void> _deleteRow(int id) =>
      (_db.delete(_db.subscriptions)..where((s) => s.id.equals(id))).go();

  /// Baris yang terlihat pemanggil: semua kecuali tombstone.
  Expression<bool> _isVisible($SubscriptionsTable s) =>
      s.syncState.equalsValue(SyncState.pendingDelete).not();

  Future<SubscriptionRow?> _findRow(int id) {
    return (_db.select(
      _db.subscriptions,
    )..where((s) => s.id.equals(id) & _isVisible(s))).getSingleOrNull();
  }
}

/// [PendingChange] untuk [row], atau `null` bila baris tidak perlu dikirim.
PendingChange? _pendingOf(SubscriptionRow row) => switch (row.syncState) {
  SyncState.pendingCreate ||
  SyncState.pendingUpdate ||
  SyncState.pendingDelete => PendingChange(
    localId: row.id,
    syncState: row.syncState,
    content: _contentOf(row),
    createAttempted: row.remoteVersion == unconfirmedCreateVersion,
  ),
  SyncState.synced || SyncState.failed => null,
};

/// Isi [row] sebagai DTO. [unconfirmedCreateVersion] dibuang di sini, jadi
/// penanda itu tidak pernah keluar dari repository dan tidak pernah sampai
/// ke server.
SubscriptionDto _contentOf(SubscriptionRow row) => SubscriptionDto.fromRow(
  row.remoteVersion == unconfirmedCreateVersion
      ? row.copyWith(remoteVersion: const Value(null))
      : row,
);

/// Status sinkron setelah pengguna mengubah baris [row].
SyncState _syncStateAfterEdit(SubscriptionRow row) => switch (row.syncState) {
  SyncState.pendingCreate => SyncState.pendingCreate,
  SyncState.synced || SyncState.pendingUpdate => SyncState.pendingUpdate,
  // Pengguna mengubah baris yang ditolak server: dicoba kirim lagi.
  SyncState.failed =>
    row.remoteId == null ? SyncState.pendingCreate : SyncState.pendingUpdate,
  // `_findRow` tidak pernah mengembalikan tombstone.
  SyncState.pendingDelete => throw StateError(
    'Langganan id ${row.id} sudah dihapus',
  ),
};

Subscription _toModel(SubscriptionRow row) => Subscription(
  id: row.id,
  name: row.name,
  priceIdr: row.priceIdr,
  billingPeriod: row.billingPeriod,
  billingDay: row.billingDay,
  billingMonth: row.billingMonth,
  nextPaymentDate: _fromDateText(row.nextPaymentDate),
  status: row.status,
  statusChangedAt: _fromDateText(row.statusChangedAt),
  categoryId: row.categoryId,
  catalogServiceId: row.catalogServiceId,
  reminderDaysBefore: row.reminderDaysBefore,
  trialStartDate: _fromNullableDateText(row.trialStartDate),
  trialEndDate: _fromNullableDateText(row.trialEndDate),
  priceAfterTrialIdr: row.priceAfterTrialIdr,
  isConverted: row.isConverted,
  createdAt: row.createdAt,
  updatedAt: row.updatedAt,
);

/// Semua kolom yang boleh diubah pemanggil. `id`, `remoteId`, `createdAt`,
/// dan kolom sinkron sengaja tidak diisi; `add` dan `update` menambahkan
/// yang perlu sendiri.
SubscriptionsCompanion _toCompanion(Subscription s) => SubscriptionsCompanion(
  name: Value(s.name),
  priceIdr: Value(s.priceIdr),
  billingPeriod: Value(s.billingPeriod),
  billingDay: Value(s.billingDay),
  billingMonth: Value(s.billingMonth),
  nextPaymentDate: Value(_toDateText(s.nextPaymentDate)),
  status: Value(s.status),
  statusChangedAt: Value(_toDateText(s.statusChangedAt)),
  categoryId: Value(s.categoryId),
  catalogServiceId: Value(s.catalogServiceId),
  reminderDaysBefore: Value(s.reminderDaysBefore),
  trialStartDate: Value(_toNullableDateText(s.trialStartDate)),
  trialEndDate: Value(_toNullableDateText(s.trialEndDate)),
  priceAfterTrialIdr: Value(s.priceAfterTrialIdr),
  isConverted: Value(s.isConverted),
  updatedAt: Value(s.updatedAt),
);

/// `DateTime.utc(2026, 1, 5)` → `'2026-01-05'`.
String _toDateText(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String? _toNullableDateText(DateTime? date) =>
    date == null ? null : _toDateText(date);

final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// `'2026-01-05'` → `DateTime.utc(2026, 1, 5)`.
///
/// Tidak memakai `DateTime.parse`, karena hasilnya waktu lokal, bukan
/// tanggal tanpa jam. Tanggal yang tidak ada (misalnya `2026-02-30`) ditolak.
DateTime _fromDateText(String text) {
  if (_datePattern.hasMatch(text)) {
    final date = DateTime.utc(
      int.parse(text.substring(0, 4)),
      int.parse(text.substring(5, 7)),
      int.parse(text.substring(8, 10)),
    );
    // DateTime.utc menggeser tanggal yang tidak ada ke bulan berikutnya.
    if (_toDateText(date) == text) return date;
  }
  throw FormatException('Tanggal bukan YYYY-MM-DD yang valid', text);
}

DateTime? _fromNullableDateText(String? text) =>
    text == null ? null : _fromDateText(text);

/// Membuang milidetik/mikrodetik dan menjadikan waktu lokal, sama seperti
/// nilai yang dibaca kembali dari Drift (keputusan C, tugas 2.1).
DateTime _truncateToSeconds(DateTime time) =>
    DateTime.fromMillisecondsSinceEpoch(
      time.millisecondsSinceEpoch ~/ 1000 * 1000,
    );
