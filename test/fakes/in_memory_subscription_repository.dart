import 'package:subscription_tracker/data/repositories/subscription_repository.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';

/// Repository palsu yang menyimpan data di memori seperti database.
///
/// Berbeda dengan `FakeSubscriptionRepository`, `watchAll` langsung mengirim
/// isi saat ini kepada setiap pendengar baru, dan `add`/`update`/`delete`
/// benar-benar mengubah isinya. Cocok untuk kode yang membaca
/// `watchAll().first` berkali-kali, seperti rutinitas harian (tugas 6.3).
class InMemorySubscriptionRepository implements SubscriptionRepository {
  InMemorySubscriptionRepository([Iterable<Subscription> initial = const []])
    : _items = [...initial];

  final List<Subscription> _items;

  /// Berapa kali `watchAll` dipanggil.
  int watchAllCount = 0;

  /// Langganan yang disimpan lewat [update], sesuai urutan panggilan.
  final updated = <Subscription>[];

  /// Isi saat ini.
  List<Subscription> get items => List.unmodifiable(_items);

  /// Mengganti seluruh isi tanpa mencatat [updated].
  void seed(Iterable<Subscription> subscriptions) => _items
    ..clear()
    ..addAll(subscriptions);

  /// Hanya mengirim isi saat ini satu kali; perubahan berikutnya tidak
  /// dikirim ke pendengar lama.
  @override
  Stream<List<Subscription>> watchAll() {
    watchAllCount++;
    return Stream.value(items);
  }

  @override
  Future<Subscription?> getById(int id) async =>
      _items.where((s) => s.id == id).firstOrNull;

  @override
  Future<Subscription> add(Subscription subscription) async {
    final maxId = _items
        .map((s) => s.id ?? 0)
        .fold(0, (max, id) => id > max ? id : max);
    final saved = subscription.copyWith(id: () => maxId + 1);
    _items.add(saved);
    return saved;
  }

  @override
  Future<Subscription> update(Subscription subscription) async {
    final index = _items.indexWhere((s) => s.id == subscription.id);
    if (index < 0) throw StateError('Langganan ${subscription.id} tidak ada');
    _items[index] = subscription;
    updated.add(subscription);
    return subscription;
  }

  @override
  Future<void> delete(int id) async => _items.removeWhere((s) => s.id == id);
}
