// dart format width=80
// ignore_for_file: unused_local_variable, unused_import
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/database/sync_state.dart';
import 'package:subscription_tracker/data/repositories/local_subscription_repository.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';

import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;

/// Ke-19 kolom tabel `subscriptions` di skema v1.
const _v1SubscriptionColumns =
    'id, remote_id, name, price_idr, billing_period, billing_day, '
    'billing_month, next_payment_date, status, status_changed_at, '
    'category_id, catalog_service_id, reminder_days_before, '
    'trial_start_date, trial_end_date, price_after_trial_idr, is_converted, '
    'created_at, updated_at';

/// Data tahap 1 yang mewakili isi HP pengguna: bulanan, tahunan, trial,
/// paused, cancelled, mingguan, pengingat mati, tanpa kategori, dari katalog,
/// dan trial yang sudah dikonversi.
const _oldSubscriptions = [
  v1.SubscriptionsData(
    id: 1,
    name: 'Netflix',
    priceIdr: 54000,
    billingPeriod: 'monthly',
    billingDay: 31,
    nextPaymentDate: '2026-12-31',
    status: 'active',
    statusChangedAt: '2026-11-01',
    categoryId: 1,
    catalogServiceId: 1,
    reminderDaysBefore: 3,
    isConverted: 0,
    createdAt: 1762000000,
    updatedAt: 1762000000,
  ),
  v1.SubscriptionsData(
    id: 2,
    name: 'Canva Pro',
    priceIdr: 1199000,
    billingPeriod: 'yearly',
    billingDay: 29,
    billingMonth: 2,
    nextPaymentDate: '2028-02-29',
    status: 'trial',
    statusChangedAt: '2026-12-01',
    categoryId: 3,
    catalogServiceId: 16,
    reminderDaysBefore: 7,
    trialStartDate: '2026-12-01',
    trialEndDate: '2026-12-31',
    priceAfterTrialIdr: 1199000,
    isConverted: 0,
    createdAt: 1764547200,
    updatedAt: 1764547200,
  ),
  v1.SubscriptionsData(
    id: 3,
    name: 'Spotify Duo',
    priceIdr: 86000,
    billingPeriod: 'monthly',
    billingDay: 15,
    nextPaymentDate: '2027-01-15',
    status: 'paused',
    statusChangedAt: '2026-12-05',
    categoryId: 2,
    catalogServiceId: 9,
    reminderDaysBefore: 1,
    isConverted: 0,
    createdAt: 1762500000,
    updatedAt: 1764900000,
  ),
  v1.SubscriptionsData(
    id: 4,
    name: 'Gym Mingguan',
    priceIdr: 25000,
    billingPeriod: 'weekly',
    billingDay: 3,
    nextPaymentDate: '2026-12-16',
    status: 'cancelled',
    statusChangedAt: '2026-12-08',
    reminderDaysBefore: null,
    isConverted: 0,
    createdAt: 1763000000,
    updatedAt: 1765100000,
  ),
  v1.SubscriptionsData(
    id: 6,
    remoteId: null,
    name: 'iCloud+ 200 GB',
    priceIdr: 45000,
    billingPeriod: 'quarterly',
    billingDay: 7,
    nextPaymentDate: '2027-01-07',
    status: 'active',
    statusChangedAt: '2026-10-07',
    categoryId: 4,
    catalogServiceId: 20,
    reminderDaysBefore: 3,
    trialStartDate: '2026-09-07',
    trialEndDate: '2026-10-07',
    priceAfterTrialIdr: 45000,
    isConverted: 1,
    createdAt: 1757200000,
    updatedAt: 1759800000,
  ),
];

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = AppDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  /// Database v1 berisi seed (sebagian) dan [_oldSubscriptions], seperti HP
  /// yang menjalankan build sebelum B.3.1.
  Future<InitializedSchema> v1WithData() async {
    final schema = await verifier.schemaAt(1);
    final old = v1.DatabaseAtV1(schema.newConnection());
    await old.batch((b) {
      b.insertAll(old.categories, const [
        v1.CategoriesData(
          id: 1,
          name: 'Hiburan',
          icon: 'movie',
          color: '#E11D48',
        ),
        v1.CategoriesData(
          id: 2,
          name: 'Musik',
          icon: 'music_note',
          color: '#16A34A',
        ),
        v1.CategoriesData(
          id: 3,
          name: 'Produktivitas',
          icon: 'work',
          color: '#2563EB',
        ),
        v1.CategoriesData(
          id: 4,
          name: 'Penyimpanan Cloud',
          icon: 'cloud',
          color: '#0891B2',
        ),
      ]);
      b.insertAll(old.catalogServices, const [
        v1.CatalogServicesData(
          id: 1,
          name: 'Netflix',
          categoryId: 1,
          isActive: 1,
        ),
        v1.CatalogServicesData(
          id: 9,
          name: 'Spotify',
          categoryId: 2,
          isActive: 1,
        ),
        v1.CatalogServicesData(
          id: 16,
          name: 'Canva Pro',
          categoryId: 3,
          isActive: 1,
        ),
        v1.CatalogServicesData(
          id: 20,
          name: 'iCloud+',
          categoryId: 4,
          isActive: 1,
        ),
      ]);
      b.insertAll(old.subscriptions, _oldSubscriptions);
    });
    // insertAll melewatkan kolom bernilai null, jadi bawaan 3 yang terisi.
    // Pengingat mati (BR-04) harus benar-benar NULL di database lama.
    await old.customStatement(
      'UPDATE subscriptions SET reminder_days_before = NULL WHERE id = 4',
    );
    await old.close();
    return schema;
  }

  List<Map<String, Object?>> query(InitializedSchema schema, String sql) => [
    for (final row in schema.rawDatabase.select(sql)) {...row},
  ];

  List<Map<String, Object?>> oldColumns(InitializedSchema schema) => query(
    schema,
    'SELECT $_v1SubscriptionColumns FROM subscriptions ORDER BY id',
  );

  List<Map<String, Object?>> seedTables(InitializedSchema schema) => [
    ...query(schema, 'SELECT * FROM categories ORDER BY id'),
    ...query(schema, 'SELECT * FROM catalog_services ORDER BY id'),
  ];

  Set<String> subscriptionColumnNames(InitializedSchema schema) => {
    for (final row in schema.rawDatabase.select(
      'PRAGMA table_info(subscriptions)',
    ))
      row['name'] as String,
  };

  int userVersion(InitializedSchema schema) =>
      schema.rawDatabase.select('PRAGMA user_version').single.columnAt(0)
          as int;

  group('v1 → v2 dengan data (SY-15)', () {
    test('semua kolom lama utuh, termasuk id', () async {
      final schema = await v1WithData();
      final before = oldColumns(schema);
      final seedBefore = seedTables(schema);
      expect(before, hasLength(_oldSubscriptions.length));
      expect(before[3]['reminder_days_before'], isNull);

      final db = AppDatabase(schema.newConnection());
      await db.select(db.subscriptions).get(); // membuka = migrasi
      await db.close();

      expect(userVersion(schema), 2);
      expect(oldColumns(schema), before);
      expect(seedTables(schema), seedBefore);
    });

    test(
      'setiap baris lama pendingCreate dengan clientRef acak yang unik',
      () async {
        final schema = await v1WithData();
        final db = AppDatabase(schema.newConnection());
        final rows = await db.select(db.subscriptions).get();
        await db.close();

        expect(rows, hasLength(_oldSubscriptions.length));
        for (final row in rows) {
          expect(row.syncState, SyncState.pendingCreate);
          expect(row.remoteId, isNull);
          expect(row.remoteVersion, isNull);
          expect(row.syncError, isNull);
          expect(row.clientRef, matches(RegExp(r'^[A-Za-z0-9_-]{22}$')));
          expect(row.clientRef, isNot(startsWith('v1-')));
        }
        expect(rows.map((r) => r.clientRef).toSet(), hasLength(rows.length));
      },
    );

    test('indeks unik clientRef ada setelah migrasi', () async {
      final schema = await v1WithData();
      final db = AppDatabase(schema.newConnection());
      final rows = await db.select(db.subscriptions).get();

      final index = query(
        schema,
        "SELECT sql FROM sqlite_master WHERE name = 'subscriptions_client_ref'",
      );
      expect(index.single['sql'], contains('UNIQUE'));
      await expectLater(
        db.customStatement(
          'UPDATE subscriptions SET client_ref = ? WHERE id = ?',
          [rows.first.clientRef, rows.last.id],
        ),
        throwsA(anything),
      );
      await db.close();
    });

    test('data terbaca utuh lewat LocalSubscriptionRepository', () async {
      final schema = await v1WithData();
      final db = AppDatabase(schema.newConnection());
      final repo = LocalSubscriptionRepository(db);

      final all = await repo.watchAll().first;
      expect(all.map((s) => s.id), [4, 1, 6, 3, 2]); // urut tanggal tagihan

      final trial = await repo.getById(2);
      expect(trial?.name, 'Canva Pro');
      expect(trial?.status, SubscriptionStatus.trial);
      expect(trial?.billingPeriod, BillingPeriod.yearly);
      expect(trial?.billingMonth, 2);
      expect(trial?.nextPaymentDate, DateTime.utc(2028, 2, 29));
      expect(trial?.trialStartDate, DateTime.utc(2026, 12, 1));
      expect(trial?.trialEndDate, DateTime.utc(2026, 12, 31));
      expect(trial?.priceAfterTrialIdr, 1199000);
      expect(trial?.reminderDaysBefore, 7);
      expect(trial?.catalogServiceId, 16);

      final noReminder = await repo.getById(4);
      // BR-04: null tetap null, bukan bawaan 3 dari kolom.
      expect(noReminder?.reminderDaysBefore, isNull);
      expect(noReminder?.categoryId, isNull);

      final converted = await repo.getById(6);
      expect(converted?.isConverted, isTrue);
      expect(converted?.billingPeriod, BillingPeriod.quarterly);
      await db.close();
    });

    test('database v1 kosong juga bermigrasi', () async {
      final schema = await verifier.schemaAt(1);
      final db = AppDatabase(schema.newConnection());
      expect(await db.select(db.subscriptions).get(), isEmpty);
      await db.close();

      expect(userVersion(schema), 2);
      expect(subscriptionColumnNames(schema), contains('client_ref'));
    });
  });

  test('gagal di tengah (setelah alterTable): kembali ke v1 utuh, '
      'percobaan berikutnya berhasil', () async {
    final schema = await v1WithData();
    final before = oldColumns(schema);
    final seedBefore = seedTables(schema);

    // Trigger ini ikut dipasang ulang oleh alterTable, lalu menggagalkan
    // langkah 2 (UPDATE client_ref), yaitu sesudah tabel dibangun ulang.
    schema.rawDatabase.execute(
      'CREATE TRIGGER uji_gagal BEFORE UPDATE ON subscriptions '
      "BEGIN SELECT RAISE(ABORT, 'uji gagal setelah alterTable'); END",
    );

    final failing = AppDatabase(schema.newConnection());
    await expectLater(
      failing.select(failing.subscriptions).get(),
      throwsA(
        predicate((e) => e.toString().contains('uji gagal setelah alterTable')),
      ),
    );
    await failing.close();

    // Rollback: versi, bentuk tabel, dan isinya kembali seperti v1.
    expect(userVersion(schema), 1);
    expect(subscriptionColumnNames(schema), isNot(contains('client_ref')));
    expect(
      query(
        schema,
        "SELECT name FROM sqlite_master WHERE name LIKE 'tmp_for_copy%'",
      ),
      isEmpty,
    );
    expect(oldColumns(schema), before);
    expect(seedTables(schema), seedBefore);

    // Penyebab dihilangkan; aplikasi dibuka lagi.
    schema.rawDatabase.execute('DROP TRIGGER uji_gagal');
    final db = AppDatabase(schema.newConnection());
    final rows = await db.select(db.subscriptions).get();
    await db.close();

    expect(userVersion(schema), 2);
    expect(rows, hasLength(_oldSubscriptions.length));
    expect(rows.every((r) => r.syncState == SyncState.pendingCreate), isTrue);
    expect(oldColumns(schema), before);
  });
}
