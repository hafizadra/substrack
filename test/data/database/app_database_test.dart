import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/database/seed_data.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  final now = DateTime(2026, 11, 17, 10);

  SubscriptionsCompanion validSubscription({
    String name = 'Spotify',
    int priceIdr = 54990,
    int billingDay = 31,
    String nextPaymentDate = '2026-01-31',
    Value<int?> categoryId = const Value.absent(),
    Value<int?> catalogServiceId = const Value.absent(),
    Value<int?> reminderDaysBefore = const Value.absent(),
  }) {
    return SubscriptionsCompanion.insert(
      name: name,
      priceIdr: priceIdr,
      billingPeriod: BillingPeriod.monthly,
      billingDay: billingDay,
      nextPaymentDate: nextPaymentDate,
      status: SubscriptionStatus.active,
      statusChangedAt: '2026-11-17',
      categoryId: categoryId,
      catalogServiceId: catalogServiceId,
      reminderDaysBefore: reminderDaysBefore,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<int> categoryIdOf(String name) async {
    final row = await (db.select(
      db.categories,
    )..where((c) => c.name.equals(name))).getSingle();
    return row.id;
  }

  Future<void> expectRejected(SubscriptionsCompanion row) {
    return expectLater(
      db.into(db.subscriptions).insert(row),
      throwsA(isA<SqliteException>()),
    );
  }

  group('seed', () {
    test('kategori bawaan terisi tepat 6 (US-02 AC5)', () async {
      final rows = await db.select(db.categories).get();

      expect(rows.map((c) => c.name), [
        'Hiburan',
        'Musik',
        'Produktivitas',
        'Penyimpanan Cloud',
        'Pendidikan',
        'Lainnya',
      ]);
    });

    test('katalog berisi 20–30 layanan aktif dengan kategori valid', () async {
      final services = await db.select(db.catalogServices).get();
      final categoryIds = (await db.select(db.categories).get())
          .map((c) => c.id)
          .toSet();

      expect(services, hasLength(seedCatalogServices.length));
      expect(services.length, inInclusiveRange(20, 30));
      expect(services.map((s) => s.name).toSet(), hasLength(services.length));
      expect(services.every((s) => s.isActive), isTrue);
      expect(services.every((s) => categoryIds.contains(s.categoryId)), isTrue);
      expect(services.map((s) => s.categoryId).toSet(), categoryIds);
    });

    test('kategori layanan sesuai seed (Spotify → Musik)', () async {
      final spotify = await (db.select(
        db.catalogServices,
      )..where((s) => s.name.equals('Spotify'))).getSingle();

      expect(spotify.categoryId, await categoryIdOf('Musik'));
    });
  });

  group('foreign key', () {
    test('PRAGMA foreign_keys menyala setelah database dibuka', () async {
      final row = await db.customSelect('PRAGMA foreign_keys').getSingle();

      expect(row.read<int>('foreign_keys'), 1);
    });

    test(
      'menghapus kategori → langganan tetap ada, categoryId null (US-02 AC5)',
      () async {
        final musik = await categoryIdOf('Musik');
        // Kategori kosong supaya RESTRICT dari katalog tidak ikut terpicu.
        await (db.delete(
          db.catalogServices,
        )..where((s) => s.categoryId.equals(musik))).go();
        final id = await db
            .into(db.subscriptions)
            .insert(validSubscription(categoryId: Value(musik)));

        await (db.delete(db.categories)..where((c) => c.id.equals(musik))).go();

        final row = await (db.select(
          db.subscriptions,
        )..where((s) => s.id.equals(id))).getSingle();
        expect(row.categoryId, isNull);
      },
    );

    test(
      'menghapus layanan katalog → langganan tetap ada, catalogServiceId null',
      () async {
        final spotify = await (db.select(
          db.catalogServices,
        )..where((s) => s.name.equals('Spotify'))).getSingle();
        final id = await db
            .into(db.subscriptions)
            .insert(validSubscription(catalogServiceId: Value(spotify.id)));

        await (db.delete(
          db.catalogServices,
        )..where((s) => s.id.equals(spotify.id))).go();

        final row = await (db.select(
          db.subscriptions,
        )..where((s) => s.id.equals(id))).getSingle();
        expect(row.catalogServiceId, isNull);
      },
    );

    test('categoryId yang tidak ada ditolak', () async {
      await expectRejected(validSubscription(categoryId: const Value(999)));
    });

    test('kategori yang masih dipakai katalog tidak bisa dihapus', () async {
      final musik = await categoryIdOf('Musik');

      await expectLater(
        (db.delete(db.categories)..where((c) => c.id.equals(musik))).go(),
        throwsA(isA<SqliteException>()),
      );
    });
  });

  group('format penyimpanan', () {
    test('uang int, tanggal teks YYYY-MM-DD, enum teks', () async {
      final id = await db.into(db.subscriptions).insert(validSubscription());

      final raw = await db
          .customSelect(
            'SELECT typeof(price_idr) AS price_type, price_idr, '
            'next_payment_date, status_changed_at, billing_period, status '
            'FROM subscriptions WHERE id = ?',
            variables: [Variable.withInt(id)],
          )
          .getSingle();

      expect(raw.read<String>('price_type'), 'integer'); // BR-08
      expect(raw.read<int>('price_idr'), 54990);
      expect(raw.read<String>('next_payment_date'), '2026-01-31'); // BR-03
      expect(raw.read<String>('status_changed_at'), '2026-11-17'); // BR-09
      expect(raw.read<String>('billing_period'), 'monthly'); // BR-01
      expect(raw.read<String>('status'), 'active'); // BR-02
    });

    test('nilai bawaan: pengingat 3 hari, isConverted false', () async {
      final id = await db.into(db.subscriptions).insert(validSubscription());

      final row = await (db.select(
        db.subscriptions,
      )..where((s) => s.id.equals(id))).getSingle();
      expect(row.reminderDaysBefore, 3); // BR-04
      expect(row.isConverted, isFalse); // BR-06
    });

    test('pengingat boleh null (mati, BR-04)', () async {
      final id = await db
          .into(db.subscriptions)
          .insert(validSubscription(reminderDaysBefore: const Value(null)));

      final row = await (db.select(
        db.subscriptions,
      )..where((s) => s.id.equals(id))).getSingle();
      expect(row.reminderDaysBefore, isNull);
    });
  });

  group('CHECK menolak data salah', () {
    test('harga di luar 1..100.000.000 (BR-08)', () async {
      await expectRejected(validSubscription(priceIdr: 0));
      await expectRejected(validSubscription(priceIdr: 100000001));
    });

    test('billingDay di luar 1..31 (BR-03)', () async {
      await expectRejected(validSubscription(billingDay: 0));
      await expectRejected(validSubscription(billingDay: 32));
    });

    test('tanggal yang bukan YYYY-MM-DD (BR-03)', () async {
      await expectRejected(validSubscription(nextPaymentDate: '2026-1-5'));
      await expectRejected(
        validSubscription(nextPaymentDate: '2026-01-31T00:00:00'),
      );
    });

    test('reminderDaysBefore selain 1, 3, 7 (BR-04)', () async {
      await expectRejected(
        validSubscription(reminderDaysBefore: const Value(2)),
      );
    });

    test('nama kosong atau hanya spasi', () async {
      await expectRejected(validSubscription(name: '   '));
    });

    test('nama kategori ganda', () async {
      await expectLater(
        db
            .into(db.categories)
            .insert(
              CategoriesCompanion.insert(
                name: 'Musik',
                icon: 'music_note',
                color: '#000000',
              ),
            ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('warna kategori bukan hex #RRGGBB', () async {
      await expectLater(
        db
            .into(db.categories)
            .insert(
              CategoriesCompanion.insert(
                name: 'Baru',
                icon: 'star',
                color: 'merah',
              ),
            ),
        throwsA(isA<SqliteException>()),
      );
    });
  });
}
