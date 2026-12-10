import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';

import '../../domain/models/billing_period.dart';
import '../../domain/models/subscription_status.dart';
import 'app_database.steps.dart';
import 'client_ref.dart';
import 'seed_data.dart';
import 'sync_state.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// Database lokal aplikasi (tahap 1).
///
/// Hanya dipakai oleh repository di `lib/data/repositories/`. Test memberi
/// [executor] sendiri, misalnya `NativeDatabase.memory()`.
@DriftDatabase(tables: [Categories, CatalogServices, Subscriptions])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'subscription_tracker'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _insertSeed();
    },
    // Drift tidak membungkus onUpgrade dalam transaksi, dan baru mencatat
    // versi baru setelah onUpgrade selesai. Tanpa transaksi, migrasi yang
    // gagal di tengah meninggalkan kolom baru dengan versi masih lama, dan
    // percobaan berikutnya gagal selamanya ("duplicate column").
    // Dengan transaksi, perubahan bentuk tabel, isi, dan `user_version`
    // tersimpan bersama atau batal bersama; percobaan berikutnya mulai dari
    // database lama yang utuh.
    onUpgrade: (m, from, to) => transaction(() async {
      await stepByStep(from1To2: _from1To2)(m, from, to);
      await customStatement('PRAGMA user_version = $to');
    }),
    // SQLite mematikan foreign key per koneksi secara bawaan, jadi harus
    // dinyalakan setiap kali database dibuka agar ON DELETE berjalan.
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// v1 → v2: kolom sinkron (B.3.1, architecture.md 7.4.2).
  ///
  /// [schema] adalah bentuk tabel v2 yang dibekukan di
  /// `app_database.steps.dart`, jadi langkah ini tetap benar walaupun
  /// `tables.dart` berubah lagi di versi berikutnya.
  Future<void> _from1To2(Migrator m, Schema2 schema) async {
    final table = schema.subscriptions;

    // 1. Bangun ulang tabel dalam bentuk v2 dan salin semua baris. SQLite
    //    tidak bisa `ADD COLUMN ... NOT NULL` tanpa nilai bawaan tetap,
    //    jadi `client_ref` diisi penampung unik sementara. `sync_state`
    //    terisi `pendingCreate` dari bawaan kolomnya; `remote_version` dan
    //    `sync_error` null. Indeks lama dipasang kembali oleh `alterTable`.
    await m.alterTable(
      TableMigration(
        table,
        newColumns: [
          table.clientRef,
          table.remoteVersion,
          table.syncState,
          table.syncError,
        ],
        columnTransformer: {
          table.clientRef: const Constant('v1-') + table.id.cast<String>(),
        },
      ),
    );

    // 2. Ganti penampung dengan clientRef acak. `v1-<id>` tidak boleh
    //    dipakai: dua HP sama-sama punya id 1, dan server menganggap
    //    clientRef yang sama di satu akun sebagai langganan yang sama.
    final rows = await customSelect('SELECT id FROM subscriptions').get();
    for (final row in rows) {
      await customStatement(
        'UPDATE subscriptions SET client_ref = ? WHERE id = ?',
        [generateClientRef(), row.read<int>('id')],
      );
    }

    // 3. Indeks unik baru dibuat setelah setiap baris punya clientRef.
    await m.createIndex(schema.subscriptionsClientRef);

    // Penanda untuk uji manual: muncul sekali, saat migrasi benar berjalan.
    debugPrint(
      'SubsTrack: migrasi database v1 → v2 selesai, '
      '${rows.length} langganan ditandai ${SyncState.pendingCreate.name}',
    );
  }

  Future<void> _insertSeed() async {
    final categoryIds = <String, int>{};
    for (final c in seedCategories) {
      categoryIds[c.name] = await into(categories).insert(
        CategoriesCompanion.insert(name: c.name, icon: c.icon, color: c.color),
      );
    }
    await batch((b) {
      b.insertAll(catalogServices, [
        for (final s in seedCatalogServices)
          CatalogServicesCompanion.insert(
            name: s.name,
            categoryId:
                categoryIds[s.categoryName] ??
                (throw StateError(
                  'Kategori seed "${s.categoryName}" untuk ${s.name} tidak ada',
                )),
          ),
      ]);
    });
  }
}
