import '../../domain/models/category.dart';

/// Pintu data kategori untuk ViewModel.
///
/// Tahap 1 hanya membaca kategori bawaan (seed). Kelola kategori (US-15)
/// dan sumber dari server (`GET /categories`, tahap 2) cukup menambah
/// implementasi baru tanpa mengubah ViewModel.
abstract interface class CategoryRepository {
  /// Semua kategori, terurut `id` naik (urutan seed, "Lainnya" terakhir).
  Future<List<Category>> getAll();

  /// `null` bila tidak ada kategori dengan [id] itu.
  Future<Category?> getById(int id);
}
