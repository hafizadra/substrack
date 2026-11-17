import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/repositories/local_category_repository.dart';
import 'package:subscription_tracker/domain/models/category.dart';

void main() {
  late AppDatabase db;
  late LocalCategoryRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = LocalCategoryRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  // US-02 AC5: kategori dipilih dari daftar bawaan.
  test('getAll mengembalikan 6 kategori seed sesuai urutan seed', () async {
    final categories = await repo.getAll();

    expect(categories.map((c) => c.name), [
      'Hiburan',
      'Musik',
      'Produktivitas',
      'Penyimpanan Cloud',
      'Pendidikan',
      'Lainnya',
    ]);
  });

  test('getAll memetakan semua kolom ke model Category', () async {
    final categories = await repo.getAll();
    final first = categories.first;

    expect(
      first,
      Category(id: first.id, name: 'Hiburan', icon: 'movie', color: '#E11D48'),
    );
  });

  test('getById menemukan kategori yang ada', () async {
    final musik = (await repo.getAll()).firstWhere((c) => c.name == 'Musik');

    expect(await repo.getById(musik.id), musik);
  });

  test('getById mengembalikan null untuk id yang tidak ada', () async {
    expect(await repo.getById(9999), isNull);
  });
}
