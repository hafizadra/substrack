import 'package:subscription_tracker/data/repositories/category_repository.dart';
import 'package:subscription_tracker/domain/models/category.dart';

/// Kategori contoh untuk test, sebagian dari seed.
const testCategories = [
  Category(id: 1, name: 'Hiburan', icon: 'movie', color: '#E11D48'),
  Category(id: 2, name: 'Musik', icon: 'music_note', color: '#16A34A'),
];

/// Repository kategori palsu untuk test ViewModel dan widget.
class FakeCategoryRepository implements CategoryRepository {
  FakeCategoryRepository({this.categories = testCategories});

  final List<Category> categories;

  /// Bila diisi, [getAll] melempar error ini.
  Object? getAllError;

  @override
  Future<List<Category>> getAll() async {
    if (getAllError case final error?) throw error;
    return categories;
  }

  @override
  Future<Category?> getById(int id) async =>
      categories.where((c) => c.id == id).firstOrNull;
}
