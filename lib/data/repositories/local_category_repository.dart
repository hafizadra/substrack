import 'package:drift/drift.dart';

import '../../domain/models/category.dart';
import '../database/app_database.dart';
import 'category_repository.dart';

/// [CategoryRepository] tahap 1: membaca kategori seed dari Drift.
class LocalCategoryRepository implements CategoryRepository {
  LocalCategoryRepository(this._db);

  final AppDatabase _db;

  @override
  Future<List<Category>> getAll() async {
    final query = _db.select(_db.categories)
      ..orderBy([(c) => OrderingTerm.asc(c.id)]);
    final rows = await query.get();
    return rows.map(_toModel).toList();
  }

  @override
  Future<Category?> getById(int id) async {
    final row = await (_db.select(
      _db.categories,
    )..where((c) => c.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toModel(row);
  }
}

Category _toModel(CategoryRow row) =>
    Category(id: row.id, name: row.name, icon: row.icon, color: row.color);
