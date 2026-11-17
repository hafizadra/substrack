import '../../domain/models/subscription.dart';

/// Satu-satunya pintu data langganan untuk ViewModel.
///
/// Hanya memakai model domain, supaya tahap 2 cukup menambah implementasi
/// baru (misalnya `SyncedSubscriptionRepository`) tanpa mengubah ViewModel.
abstract interface class SubscriptionRepository {
  /// Semua langganan, terurut `nextPaymentDate` lalu `id` (naik). Stream
  /// mengirim daftar baru setiap kali data berubah.
  Stream<List<Subscription>> watchAll();

  /// `null` bila tidak ada langganan dengan [id] itu.
  Future<Subscription?> getById(int id);

  /// Menyimpan langganan baru. [subscription] harus belum punya `id`
  /// (selain itu [ArgumentError]). `createdAt` dan `updatedAt` diisi
  /// repository; nilai dari pemanggil diabaikan.
  ///
  /// Mengembalikan langganan seperti yang tersimpan (dengan `id`).
  Future<Subscription> add(Subscription subscription);

  /// Mengganti langganan yang sudah ada. `createdAt` tetap nilai lama,
  /// `updatedAt` diisi repository. `statusChangedAt` disimpan apa adanya:
  /// pemanggil yang mengisinya saat status berubah (BR-09).
  ///
  /// Melempar [StateError] bila `id` null atau tidak ada di database.
  Future<Subscription> update(Subscription subscription);

  /// Menghapus langganan [id]. Tidak melakukan apa-apa bila tidak ada.
  Future<void> delete(int id);
}
