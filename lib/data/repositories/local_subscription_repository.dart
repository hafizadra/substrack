import 'package:drift/drift.dart';

import '../../domain/models/subscription.dart';
import '../database/app_database.dart';
import 'subscription_repository.dart';

/// [SubscriptionRepository] tahap 1: data disimpan di Drift (offline).
///
/// Konversi baris Drift ↔ model domain hanya terjadi di file ini:
/// - tanggal tagihan/trial: teks `YYYY-MM-DD` ↔ `DateTime.utc(y, m, d)`;
/// - enum: sudah diubah otomatis oleh kolom `textEnum`;
/// - `createdAt`/`updatedAt`: Drift menyimpan detik Unix dan membacanya
///   sebagai waktu lokal, jadi waktu dari [clock] dipotong ke detik lebih dulu.
class LocalSubscriptionRepository implements SubscriptionRepository {
  /// [clock] memberi waktu sekarang; test mengisinya dengan waktu tetap.
  LocalSubscriptionRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  @override
  Stream<List<Subscription>> watchAll() {
    final query = _db.select(_db.subscriptions)
      ..orderBy([
        (s) => OrderingTerm.asc(s.nextPaymentDate),
        (s) => OrderingTerm.asc(s.id),
      ]);
    return query.watch().map((rows) => rows.map(_toModel).toList());
  }

  @override
  Future<Subscription?> getById(int id) async {
    final row = await _findRow(id);
    return row == null ? null : _toModel(row);
  }

  @override
  Future<Subscription> add(Subscription subscription) async {
    if (subscription.id != null) {
      throw ArgumentError.value(
        subscription.id,
        'subscription.id',
        'Langganan baru belum boleh punya id',
      );
    }
    final now = _truncateToSeconds(_clock());
    final saved = subscription.copyWith(createdAt: now, updatedAt: now);
    final id = await _db
        .into(_db.subscriptions)
        .insert(_toCompanion(saved).copyWith(createdAt: Value(now)));
    // Tugas 6.2: jadwalkan notifikasi langganan ini.
    return saved.copyWith(id: () => id);
  }

  @override
  Future<Subscription> update(Subscription subscription) {
    final id = subscription.id;
    if (id == null) {
      throw StateError('Langganan yang belum disimpan tidak bisa diubah');
    }
    // Transaksi: baca createdAt lama dan tulis perubahan sebagai satu langkah.
    return _db.transaction(() async {
      final existing = await _findRow(id);
      if (existing == null) {
        throw StateError('Langganan dengan id $id tidak ada');
      }
      final saved = subscription.copyWith(
        createdAt: existing.createdAt,
        updatedAt: _truncateToSeconds(_clock()),
      );
      // createdAt dan remoteId tidak ada di companion (Value.absent), jadi
      // nilai lamanya di database tidak tertimpa.
      await (_db.update(
        _db.subscriptions,
      )..where((s) => s.id.equals(id))).write(_toCompanion(saved));
      // Tugas 6.2: batalkan lalu jadwalkan ulang notifikasi langganan ini.
      return saved;
    });
  }

  @override
  Future<void> delete(int id) async {
    await (_db.delete(_db.subscriptions)..where((s) => s.id.equals(id))).go();
    // Tugas 6.2: batalkan semua notifikasi langganan ini (BR-10).
  }

  Future<SubscriptionRow?> _findRow(int id) {
    return (_db.select(
      _db.subscriptions,
    )..where((s) => s.id.equals(id))).getSingleOrNull();
  }
}

Subscription _toModel(SubscriptionRow row) => Subscription(
  id: row.id,
  name: row.name,
  priceIdr: row.priceIdr,
  billingPeriod: row.billingPeriod,
  billingDay: row.billingDay,
  billingMonth: row.billingMonth,
  nextPaymentDate: _fromDateText(row.nextPaymentDate),
  status: row.status,
  statusChangedAt: _fromDateText(row.statusChangedAt),
  categoryId: row.categoryId,
  catalogServiceId: row.catalogServiceId,
  reminderDaysBefore: row.reminderDaysBefore,
  trialStartDate: _fromNullableDateText(row.trialStartDate),
  trialEndDate: _fromNullableDateText(row.trialEndDate),
  priceAfterTrialIdr: row.priceAfterTrialIdr,
  isConverted: row.isConverted,
  createdAt: row.createdAt,
  updatedAt: row.updatedAt,
);

/// Semua kolom yang boleh diubah pemanggil. `id`, `remoteId`, dan `createdAt`
/// sengaja tidak diisi; `add` menambahkan `createdAt` sendiri.
SubscriptionsCompanion _toCompanion(Subscription s) => SubscriptionsCompanion(
  name: Value(s.name),
  priceIdr: Value(s.priceIdr),
  billingPeriod: Value(s.billingPeriod),
  billingDay: Value(s.billingDay),
  billingMonth: Value(s.billingMonth),
  nextPaymentDate: Value(_toDateText(s.nextPaymentDate)),
  status: Value(s.status),
  statusChangedAt: Value(_toDateText(s.statusChangedAt)),
  categoryId: Value(s.categoryId),
  catalogServiceId: Value(s.catalogServiceId),
  reminderDaysBefore: Value(s.reminderDaysBefore),
  trialStartDate: Value(_toNullableDateText(s.trialStartDate)),
  trialEndDate: Value(_toNullableDateText(s.trialEndDate)),
  priceAfterTrialIdr: Value(s.priceAfterTrialIdr),
  isConverted: Value(s.isConverted),
  updatedAt: Value(s.updatedAt),
);

/// `DateTime.utc(2026, 1, 5)` → `'2026-01-05'`.
String _toDateText(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String? _toNullableDateText(DateTime? date) =>
    date == null ? null : _toDateText(date);

final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// `'2026-01-05'` → `DateTime.utc(2026, 1, 5)`.
///
/// Tidak memakai `DateTime.parse`, karena hasilnya waktu lokal, bukan
/// tanggal tanpa jam. Tanggal yang tidak ada (misalnya `2026-02-30`) ditolak.
DateTime _fromDateText(String text) {
  if (_datePattern.hasMatch(text)) {
    final date = DateTime.utc(
      int.parse(text.substring(0, 4)),
      int.parse(text.substring(5, 7)),
      int.parse(text.substring(8, 10)),
    );
    // DateTime.utc menggeser tanggal yang tidak ada ke bulan berikutnya.
    if (_toDateText(date) == text) return date;
  }
  throw FormatException('Tanggal bukan YYYY-MM-DD yang valid', text);
}

DateTime? _fromNullableDateText(String? text) =>
    text == null ? null : _fromDateText(text);

/// Membuang milidetik/mikrodetik dan menjadikan waktu lokal, sama seperti
/// nilai yang dibaca kembali dari Drift (keputusan C, tugas 2.1).
DateTime _truncateToSeconds(DateTime time) =>
    DateTime.fromMillisecondsSinceEpoch(
      time.millisecondsSinceEpoch ~/ 1000 * 1000,
    );
