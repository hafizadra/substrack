// `.check(kolom...)` merujuk getter kolomnya sendiri. Ini pola resmi Drift:
// getter hanya dibaca build_runner, bukan dipanggil berulang saat runtime.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import '../../domain/models/billing_period.dart';
import '../../domain/models/subscription_status.dart';
import 'client_ref.dart';
import 'sync_state.dart';

// Definisi tabel Drift tahap 1 (architecture.md bagian 4).
//
// Aturan penyimpanan:
// - Uang: `integer()` rupiah bulat.
// - Tanggal tagihan/trial: teks `YYYY-MM-DD`; konversi ke `DateTime` hanya di
//   repository (tugas 2.2).
// - Enum: `textEnum`, disimpan sebagai `.name` (contoh `'active'`).
// Kelas data diberi akhiran `Row` agar tidak bentrok dengan model domain.

@DataClassName('CategoryRow')
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 50).unique()();

  /// Nama ikon Material, contoh `movie`.
  TextColumn get icon => text()();

  /// Warna hex, contoh `#4F46E5`.
  TextColumn get color => text()();

  @override
  List<String> get customConstraints => [
    "CHECK (color GLOB '#[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]"
        "[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]')",
  ];
}

/// Katalog layanan populer (seed; dipakai UI di rilis 2, US-03).
@DataClassName('CatalogServiceRow')
@TableIndex(name: 'catalog_services_category_id', columns: {#categoryId})
class CatalogServices extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100).unique()();

  /// Kategori yang masih dipakai katalog tidak boleh dihapus.
  IntColumn get categoryId =>
      integer().references(Categories, #id, onDelete: KeyAction.restrict)();
  TextColumn get logoAsset => text().nullable()();

  /// Tautan pembatalan (US-13, rilis 3).
  TextColumn get cancellationUrl => text().nullable()();

  /// `false` = dinonaktifkan admin (US-14), bukan dihapus.
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

@DataClassName('SubscriptionRow')
@TableIndex(name: 'subscriptions_status', columns: {#status})
@TableIndex(
  name: 'subscriptions_next_payment_date',
  columns: {#nextPaymentDate},
)
@TableIndex(name: 'subscriptions_category_id', columns: {#categoryId})
@TableIndex(
  name: 'subscriptions_catalog_service_id',
  columns: {#catalogServiceId},
)
// Keunikan lewat indeks terpisah, bukan `.unique()` di kolom: SQLite tidak
// bisa menambah kolom UNIQUE, dan migrasi v1 → v2 membuat indeks ini setelah
// kolomnya terisi. Bentuknya sama untuk install baru dan hasil migrasi.
@TableIndex(
  name: 'subscriptions_client_ref',
  columns: {#clientRef},
  unique: true,
)
class Subscriptions extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// ID di server; diisi tahap 2.
  IntColumn get remoteId => integer().nullable().unique()();
  TextColumn get name => text()
      .withLength(min: 1, max: 100)
      .check(name.trim().length.isBetweenValues(1, 100))();

  /// BR-08.
  IntColumn get priceIdr =>
      integer().check(priceIdr.isBetweenValues(1, 100000000))();
  TextColumn get billingPeriod => textEnum<BillingPeriod>().check(
    billingPeriod.isIn(BillingPeriod.values.map((p) => p.name)),
  )();

  /// BR-03.
  IntColumn get billingDay =>
      integer().check(billingDay.isBetweenValues(1, 31))();

  /// Hanya untuk YEARLY (dijaga di domain, BR-03).
  IntColumn get billingMonth =>
      integer().nullable().check(billingMonth.isBetweenValues(1, 12))();
  TextColumn get nextPaymentDate => text()();
  TextColumn get status => textEnum<SubscriptionStatus>().check(
    status.isIn(SubscriptionStatus.values.map((s) => s.name)),
  )();

  /// BR-09.
  TextColumn get statusChangedAt => text()();

  /// `null` = Tanpa Kategori.
  IntColumn get categoryId => integer().nullable().references(
    Categories,
    #id,
    onDelete: KeyAction.setNull,
  )();
  IntColumn get catalogServiceId => integer().nullable().references(
    CatalogServices,
    #id,
    onDelete: KeyAction.setNull,
  )();

  /// `null` = pengingat mati (BR-04); nilai sama dengan
  /// `ReminderPlanner.allowedDays`.
  IntColumn get reminderDaysBefore => integer()
      .nullable()
      .withDefault(const Constant(3))
      .check(reminderDaysBefore.isIn(const [1, 3, 7]))();

  /// BR-06.
  TextColumn get trialStartDate => text().nullable()();
  TextColumn get trialEndDate => text().nullable()();
  IntColumn get priceAfterTrialIdr => integer().nullable().check(
    priceAfterTrialIdr.isBetweenValues(1, 100000000),
  )();
  BoolColumn get isConverted => boolean().withDefault(const Constant(false))();

  /// Disimpan Drift sebagai detik Unix (tanpa milidetik).
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  // Kolom sinkron (skema v2, B.3.1; architecture.md 7.4.2). Sengaja di akhir
  // tabel, supaya urutan kolom hasil migrasi sama dengan install baru.

  /// Penanda acak buatan HP, unik (indeks `subscriptions_client_ref`).
  /// `clientDefault` diisi Dart saat insert, jadi tidak ada bawaan di SQL.
  TextColumn get clientRef => text().clientDefault(generateClientRef)();

  /// `version` server terakhir yang diketahui; `null` = belum pernah terkirim.
  IntColumn get remoteVersion => integer().nullable()();
  TextColumn get syncState => textEnum<SyncState>()
      .withDefault(Constant(SyncState.pendingCreate.name))
      .check(syncState.isIn(SyncState.values.map((s) => s.name)))();

  /// Pesan 400 dari server untuk baris `failed`.
  TextColumn get syncError => text().nullable()();

  // GLOB mencocokkan seluruh teks; NULL lolos CHECK, jadi kolom nullable aman.
  @override
  List<String> get customConstraints => [
    "CHECK (next_payment_date GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]')",
    "CHECK (status_changed_at GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]')",
    "CHECK (trial_start_date GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]')",
    "CHECK (trial_end_date GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]')",
  ];
}
