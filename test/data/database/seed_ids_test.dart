import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/database/app_database.dart';

// Pengunci ID seed (temuan R4 no. 9, entri B.3.0 di progress.md).
//
// Seed aplikasi tidak menulis ID eksplisit, jadi ID mengikuti urutan insert.
// Server (`substrack-api` `V2__seed.sql`) menulis ID eksplisit dan memeriksa
// keberadaannya saat langganan dikirim. Kalau urutan seed di aplikasi
// berubah, categoryId/catalogServiceId di HP menunjuk baris lain di server.
// Daftar di bawah disalin dari `V2__seed.sql`; jangan diubah tanpa mengubah
// server juga.

const _serverCategories = [
  (id: 1, name: 'Hiburan'),
  (id: 2, name: 'Musik'),
  (id: 3, name: 'Produktivitas'),
  (id: 4, name: 'Penyimpanan Cloud'),
  (id: 5, name: 'Pendidikan'),
  (id: 6, name: 'Lainnya'),
];

const _serverCatalog = [
  (id: 1, name: 'Netflix', categoryId: 1),
  (id: 2, name: 'Disney+ Hotstar', categoryId: 1),
  (id: 3, name: 'Prime Video', categoryId: 1),
  (id: 4, name: 'Vidio', categoryId: 1),
  (id: 5, name: 'Viu', categoryId: 1),
  (id: 6, name: 'WeTV', categoryId: 1),
  (id: 7, name: 'iQIYI', categoryId: 1),
  (id: 8, name: 'HBO GO', categoryId: 1),
  (id: 9, name: 'Spotify', categoryId: 2),
  (id: 10, name: 'YouTube Premium', categoryId: 2),
  (id: 11, name: 'Apple Music', categoryId: 2),
  (id: 12, name: 'Joox', categoryId: 2),
  (id: 13, name: 'YouTube Music', categoryId: 2),
  (id: 14, name: 'Microsoft 365', categoryId: 3),
  (id: 15, name: 'Notion', categoryId: 3),
  (id: 16, name: 'Canva Pro', categoryId: 3),
  (id: 17, name: 'ChatGPT Plus', categoryId: 3),
  (id: 18, name: 'Adobe Creative Cloud', categoryId: 3),
  (id: 19, name: 'Google One', categoryId: 4),
  (id: 20, name: 'iCloud+', categoryId: 4),
  (id: 21, name: 'Dropbox', categoryId: 4),
  (id: 22, name: 'Duolingo Super', categoryId: 5),
  (id: 23, name: 'Coursera Plus', categoryId: 5),
  (id: 24, name: 'Ruangguru', categoryId: 5),
  (id: 25, name: 'Xbox Game Pass', categoryId: 6),
];

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('ID kategori sama dengan V2__seed.sql server', () async {
    final rows = await db.select(db.categories).get();
    rows.sort((a, b) => a.id.compareTo(b.id));

    expect([for (final c in rows) (id: c.id, name: c.name)], _serverCategories);
  });

  test('ID dan kategori katalog sama dengan V2__seed.sql server', () async {
    final rows = await db.select(db.catalogServices).get();
    rows.sort((a, b) => a.id.compareTo(b.id));

    expect([
      for (final s in rows) (id: s.id, name: s.name, categoryId: s.categoryId),
    ], _serverCatalog);
  });
}
