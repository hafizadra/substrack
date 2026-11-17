import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../domain/models/billing_period.dart';
import '../../domain/models/subscription_status.dart';
import 'seed_data.dart';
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
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _insertSeed();
    },
    // SQLite mematikan foreign key per koneksi secara bawaan, jadi harus
    // dinyalakan setiap kali database dibuka agar ON DELETE berjalan.
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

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
