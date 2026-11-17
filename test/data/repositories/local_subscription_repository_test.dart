import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/repositories/local_subscription_repository.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

void main() {
  late AppDatabase db;
  late LocalSubscriptionRepository repo;
  // Milidetik sengaja diisi: repository harus membuangnya (keputusan C, 2.1).
  late DateTime now;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    now = DateTime(2026, 11, 17, 10, 0, 0, 750);
    repo = LocalSubscriptionRepository(db, clock: () => now);
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> categoryIdOf(String name) async {
    final row = await (db.select(
      db.categories,
    )..where((c) => c.name.equals(name))).getSingle();
    return row.id;
  }

  Subscription monthly({
    String name = 'Spotify',
    DateTime? nextPaymentDate,
    int? categoryId,
  }) => Subscription(
    name: name,
    priceIdr: 54990,
    billingPeriod: BillingPeriod.monthly,
    billingDay: 31,
    nextPaymentDate: nextPaymentDate ?? DateTime.utc(2026, 12, 31),
    status: SubscriptionStatus.active,
    statusChangedAt: DateTime.utc(2026, 11, 17),
    categoryId: categoryId,
    // Diabaikan oleh add: repository mengisi dari clock.
    createdAt: DateTime(2000),
    updatedAt: DateTime(2000),
  );

  Subscription yearlyTrial() => Subscription(
    name: 'Canva Pro',
    priceIdr: 1199000,
    billingPeriod: BillingPeriod.yearly,
    billingDay: 29,
    billingMonth: 2,
    nextPaymentDate: DateTime.utc(2028, 2, 29),
    status: SubscriptionStatus.trial,
    statusChangedAt: DateTime.utc(2026, 11, 17),
    reminderDaysBefore: null,
    trialStartDate: DateTime.utc(2026, 11, 17),
    trialEndDate: DateTime.utc(2026, 12, 17),
    priceAfterTrialIdr: 1199000,
    createdAt: DateTime(2000),
    updatedAt: DateTime(2000),
  );

  group('round-trip', () {
    test('langganan bulanan aktif tersimpan dan terbaca sama', () async {
      final categoryId = await categoryIdOf('Musik');
      final added = await repo.add(monthly(categoryId: categoryId));

      expect(added.id, isNotNull);
      expect(await repo.getById(added.id!), added);
      // BR-01, BR-02: enum siklus dan status kembali sebagai enum.
      expect(added.billingPeriod, BillingPeriod.monthly);
      expect(added.status, SubscriptionStatus.active);
      // BR-04: pengingat bawaan H-3.
      expect(added.reminderDaysBefore, 3);
      expect(added.categoryId, categoryId);
    });

    test(
      'trial tahunan dengan pengingat mati tersimpan dan terbaca sama',
      () async {
        final added = await repo.add(yearlyTrial());
        final read = await repo.getById(added.id!);

        expect(read, added);
        // BR-03: tahunan 29 Feb pada tahun kabisat tidak bergeser.
        expect(read!.nextPaymentDate, DateTime.utc(2028, 2, 29));
        expect(read.billingMonth, 2);
        // BR-04: null = pengingat mati, bukan diganti nilai bawaan 3.
        expect(read.reminderDaysBefore, isNull);
        // BR-06: field trial ikut tersimpan.
        expect(read.status, SubscriptionStatus.trial);
        expect(read.trialStartDate, DateTime.utc(2026, 11, 17));
        expect(read.trialEndDate, DateTime.utc(2026, 12, 17));
        expect(read.priceAfterTrialIdr, 1199000);
      },
    );

    test('semua nilai enum kembali utuh', () async {
      for (final period in BillingPeriod.values) {
        for (final status in SubscriptionStatus.values) {
          final added = await repo.add(
            monthly().copyWith(billingPeriod: period, status: status),
          );
          final read = await repo.getById(added.id!);
          expect(read!.billingPeriod, period);
          expect(read.status, status);
        }
      }
    });

    test('tanggal disimpan sebagai teks YYYY-MM-DD dan kembali UTC', () async {
      final added = await repo.add(
        monthly(nextPaymentDate: DateTime.utc(2026, 1, 5)),
      );

      final row = await (db.select(
        db.subscriptions,
      )..where((s) => s.id.equals(added.id!))).getSingle();
      expect(row.nextPaymentDate, '2026-01-05');
      expect(row.statusChangedAt, '2026-11-17');
      expect(row.trialStartDate, isNull);

      final read = await repo.getById(added.id!);
      expect(read!.nextPaymentDate, DateTime.utc(2026, 1, 5));
      expect(read.nextPaymentDate.isUtc, isTrue);
    });
  });

  group('createdAt dan updatedAt', () {
    test('add mengisi keduanya dari clock, dipotong ke detik', () async {
      final added = await repo.add(monthly());

      expect(added.createdAt, DateTime(2026, 11, 17, 10));
      expect(added.updatedAt, DateTime(2026, 11, 17, 10));
      expect(added.createdAt.isUtc, isFalse);
    });

    test('update mempertahankan createdAt dan memajukan updatedAt', () async {
      final added = await repo.add(monthly());

      now = DateTime(2026, 11, 18, 8, 30, 15, 999);
      final updated = await repo.update(
        // createdAt dari pemanggil diabaikan; nilai lama di database dipakai.
        added.copyWith(priceIdr: 59990, createdAt: DateTime(1999)),
      );

      expect(updated.createdAt, DateTime(2026, 11, 17, 10));
      expect(updated.updatedAt, DateTime(2026, 11, 18, 8, 30, 15));
      expect(updated.priceIdr, 59990);
      expect(await repo.getById(added.id!), updated);
    });
  });

  group('update', () {
    test('mengosongkan field nullable', () async {
      final categoryId = await categoryIdOf('Musik');
      final added = await repo.add(monthly(categoryId: categoryId));

      final updated = await repo.update(
        added.copyWith(categoryId: () => null, reminderDaysBefore: () => null),
      );

      final read = await repo.getById(added.id!);
      expect(read, updated);
      expect(read!.categoryId, isNull);
      // BR-04: pengingat dimatikan.
      expect(read.reminderDaysBefore, isNull);
    });

    test('statusChangedAt disimpan apa adanya dari pemanggil', () async {
      final added = await repo.add(monthly());

      // BR-09: repository tidak mengisi statusChangedAt sendiri.
      final updated = await repo.update(
        added.copyWith(status: SubscriptionStatus.paused),
      );

      expect(updated.statusChangedAt, DateTime.utc(2026, 11, 17));
      expect(
        (await repo.getById(added.id!))!.statusChangedAt,
        DateTime.utc(2026, 11, 17),
      );
    });

    test('tidak menimpa remoteId', () async {
      final added = await repo.add(monthly());
      await (db.update(db.subscriptions)..where((s) => s.id.equals(added.id!)))
          .write(const SubscriptionsCompanion(remoteId: Value(42)));

      await repo.update(added.copyWith(name: 'Spotify Duo'));

      final row = await (db.select(
        db.subscriptions,
      )..where((s) => s.id.equals(added.id!))).getSingle();
      expect(row.remoteId, 42);
      expect(row.name, 'Spotify Duo');
    });

    test('id null melempar StateError', () {
      expect(() => repo.update(monthly()), throwsStateError);
    });

    test('id yang tidak ada melempar StateError', () async {
      await expectLater(
        repo.update(monthly().copyWith(id: () => 999)),
        throwsStateError,
      );
    });
  });

  group('add', () {
    test('model yang sudah punya id melempar ArgumentError', () {
      expect(
        () => repo.add(monthly().copyWith(id: () => 1)),
        throwsArgumentError,
      );
    });
  });

  group('getById dan delete', () {
    test('id yang tidak ada menghasilkan null', () async {
      expect(await repo.getById(999), isNull);
    });

    test('delete menghapus langganan', () async {
      final added = await repo.add(monthly());

      await repo.delete(added.id!);

      expect(await repo.getById(added.id!), isNull);
    });

    test('delete id yang tidak ada tidak melakukan apa-apa', () async {
      final added = await repo.add(monthly());

      await repo.delete(999);

      expect(await repo.getById(added.id!), added);
    });
  });

  group('watchAll', () {
    test('ikut berubah setelah tambah, ubah, dan hapus', () async {
      // StreamIterator menunggu satu kiriman per langkah, jadi setiap
      // perubahan pasti teramati sebelum perubahan berikutnya.
      final emissions = StreamIterator(repo.watchAll());
      addTearDown(emissions.cancel);

      Future<List<Subscription>> next() async {
        expect(await emissions.moveNext(), isTrue);
        return emissions.current;
      }

      expect(await next(), isEmpty);

      final later = await repo.add(
        monthly(name: 'Netflix', nextPaymentDate: DateTime.utc(2027, 1, 10)),
      );
      expect(await next(), [later]);

      final sooner = await repo.add(
        monthly(name: 'Spotify', nextPaymentDate: DateTime.utc(2026, 12, 1)),
      );
      // Terurut nextPaymentDate naik.
      expect(await next(), [sooner, later]);

      final renamed = await repo.update(later.copyWith(name: 'Netflix HD'));
      expect(await next(), [sooner, renamed]);

      await repo.delete(sooner.id!);
      expect(await next(), [renamed]);
    });

    test('tanggal sama diurutkan menurut id', () async {
      final date = DateTime.utc(2026, 12, 1);
      final first = await repo.add(monthly(name: 'B', nextPaymentDate: date));
      final second = await repo.add(monthly(name: 'A', nextPaymentDate: date));

      expect(await repo.watchAll().first, [first, second]);
    });
  });
}
