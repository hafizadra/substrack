import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/api/subscription_dto.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/repositories/local_subscription_repository.dart';
import 'package:subscription_tracker/domain/logic/billing_date_calculator.dart';
import 'package:subscription_tracker/domain/logic/trial_resolver.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

import '../../fakes/subscription_examples.dart';
import '../../fakes/subscription_server_rules.dart';

// Tugas B.3.2, pemeriksaan R4 (architecture.md 7.4.8): data yang dibuat
// aplikasi lewat form dan rutinitas harian diterima aturan server.
//
// (a) Salinan aturan server di test/fakes/subscription_server_rules.dart
//     dicek terhadap contoh server dan pelanggaran yang sudah diketahui.
// (b) Data uji MTR 1.5 (D1–D6) dan AT-04 … AT-13 disimpan lewat
//     LocalSubscriptionRepository, lalu body POST/PUT-nya diperiksa.

Map<String, Object?> _decode(String json) =>
    Map<String, Object?>.from(jsonDecode(json) as Map);

void main() {
  group('(a) salinan aturan server', () {
    for (final MapEntry(key: label, value: example) in createExamples.entries) {
      test('contoh $label diterima', () {
        expect(serverRuleViolations(_decode(example)), isEmpty);
      });
    }

    test('contoh UBAH diterima sebagai PUT', () {
      expect(
        serverRuleViolations(_decode(exampleUbah), forUpdate: true),
        isEmpty,
      );
    });

    final bulanan = _decode(exampleBulanan);
    final trial = _decode(exampleTrial);
    final tahunan = _decode(exampleTahunan);

    final rejected = <String, (Map<String, Object?>, Map<String, String>)>{
      'BR-03: YEARLY tanpa billingMonth': (
        {...tahunan, 'billingMonth': null},
        {'billingMonth': billingMonthRequiredYearly},
      ),
      'BR-03: MONTHLY dengan billingMonth': (
        {...bulanan, 'billingMonth': 12},
        {'billingMonth': billingMonthOnlyYearly},
      ),
      'BR-04: WEEKLY dengan pengingat 7 hari': (
        {...bulanan, 'billingPeriod': 'WEEKLY', 'reminderDaysBefore': 7},
        {'reminderDaysBefore': reminderWeekly},
      ),
      'BR-04: pengingat 2 hari': (
        {...bulanan, 'reminderDaysBefore': 2},
        {'reminderDaysBefore': reminderChoices},
      ),
      'BR-06: TRIAL tanpa harga setelah trial': (
        {...trial, 'priceAfterTrialIdr': null},
        {'priceAfterTrialIdr': trialPriceRequired},
      ),
      'BR-06: TRIAL dengan biaya beda dari harga setelah trial': (
        {...trial, 'priceIdr': 1},
        {'priceIdr': trialPriceSame},
      ),
      'US-12 AC5: trial berakhir sebelum mulai (juga untuk CANCELLED)': (
        {...trial, 'status': 'CANCELLED', 'trialEndDate': '2026-11-30'},
        {'trialEndDate': trialRange},
      ),
      'BR-08: biaya 0': ({...bulanan, 'priceIdr': 0}, {'priceIdr': priceRange}),
      'BR-08: biaya 100.000.001': (
        {...bulanan, 'priceIdr': 100000001},
        {'priceIdr': priceRange},
      ),
      'nama spasi saja': ({...bulanan, 'name': '   '}, {'name': nameRequired}),
      'nama 101 karakter': (
        {...bulanan, 'name': 'N' * 101},
        {'name': nameTooLong},
      ),
      'enum huruf kecil (R4 no. 6)': (
        {...bulanan, 'status': 'active'},
        {'status': wrongType},
      ),
      'clientRef dengan titik': (
        {...bulanan, 'clientRef': 'a.b'},
        {'clientRef': clientRefFormat},
      ),
      'kategori 7 tidak ada di seed server': (
        {...bulanan, 'categoryId': 7},
        {'categoryId': categoryMissing},
      ),
      'katalog 26 tidak ada di seed server': (
        {...bulanan, 'catalogServiceId': 26},
        {'catalogServiceId': catalogMissing},
      ),
    };

    for (final MapEntry(key: label, value: (body, errors))
        in rejected.entries) {
      test('ditolak: $label', () {
        expect(serverRuleViolations(body), errors);
      });
    }

    test('PUT tanpa version ditolak', () {
      expect(serverRuleViolations(bulanan, forUpdate: true), {
        'version': versionRequired,
      });
    });

    test('nama "  Netflix  " diterima (server men-trim)', () {
      expect(
        serverRuleViolations({...bulanan, 'name': '  Netflix  '}),
        isEmpty,
      );
    });

    test('tanggal trial sama diterima (trial satu hari)', () {
      expect(
        serverRuleViolations({
          ...trial,
          'trialStartDate': '2026-12-31',
          'trialEndDate': '2026-12-31',
        }),
        isEmpty,
      );
    });
  });

  group('(b) data uji MTR dan AT diterima server', () {
    late AppDatabase db;
    late LocalSubscriptionRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = LocalSubscriptionRepository(db, clock: () => DateTime(2026, 12));
    });

    tearDown(() => db.close());

    // Kategori seed (urutan sama dengan V2__seed.sql, seed_ids_test).
    const hiburan = 1;
    const musik = 2;
    const produktivitas = 3;

    /// ACTIVE baru seperti yang dibuat form (subscription_form_view_model,
    /// mode tambah): anchor BR-03 dari tanggal yang dipilih.
    Subscription active(
      String name,
      int price,
      BillingPeriod period,
      DateTime date, {
      required DateTime today,
      int? categoryId,
      int? reminder = 3,
    }) {
      final anchor = BillingDateCalculator.anchorOf(date, period);
      return Subscription(
        name: name,
        priceIdr: price,
        billingPeriod: period,
        billingDay: anchor.billingDay,
        billingMonth: anchor.billingMonth,
        nextPaymentDate: date,
        status: SubscriptionStatus.active,
        statusChangedAt: today,
        categoryId: categoryId,
        reminderDaysBefore: reminder,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );
    }

    /// TRIAL baru seperti form: biaya = harga setelah trial, anchor dari
    /// tanggal berakhir (BR-06).
    Subscription trial(
      String name,
      int priceAfterTrial,
      DateTime start,
      DateTime end, {
      required DateTime today,
    }) {
      final anchor = BillingDateCalculator.anchorOf(end, BillingPeriod.monthly);
      return Subscription(
        name: name,
        priceIdr: priceAfterTrial,
        billingPeriod: BillingPeriod.monthly,
        billingDay: anchor.billingDay,
        billingMonth: anchor.billingMonth,
        nextPaymentDate: end,
        status: SubscriptionStatus.trial,
        statusChangedAt: today,
        trialStartDate: start,
        trialEndDate: end,
        priceAfterTrialIdr: priceAfterTrial,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );
    }

    /// Body POST dan PUT dari baris Drift yang tersimpan, diperiksa aturan
    /// server. Mengembalikan pelanggaran per nama langganan.
    Future<Map<String, Map<String, String>>> violationsOfAllRows() async {
      final rows = await db.select(db.subscriptions).get();
      return {
        for (final row in rows)
          for (final (kind, body, forUpdate) in [
            ('POST', SubscriptionDto.fromRow(row).toCreateJson(), false),
            (
              'PUT',
              {
                ...SubscriptionDto.fromRow(row).toCreateJson()
                  ..remove('clientRef'),
                'version': 0,
              },
              true,
            ),
          ])
            if (serverRuleViolations(
                  // Lewat teks JSON, seperti di jaringan.
                  _decode(jsonEncode(body)),
                  forUpdate: forUpdate,
                )
                case final errors when errors.isNotEmpty)
              '${row.name} ($kind)': errors,
      };
    }

    test('MTR 1.5 D1–D6 (BR-03, BR-04, BR-06, BR-08)', () async {
      final h = DateTime.utc(2026, 12, 10);
      DateTime plus(int days) => h.add(Duration(days: days));

      for (final s in [
        active('Netflix', 54990, BillingPeriod.monthly, plus(10), today: h),
        // BR-04: mingguan dengan pengingat 3 hari.
        active('Spotify', 15000, BillingPeriod.weekly, plus(5), today: h),
        trial('Canva', 95000, h, plus(5), today: h),
        // BR-04: pengingat mati → reminderDaysBefore null.
        active(
          'iCloud',
          15000,
          BillingPeriod.monthly,
          plus(10),
          today: h,
          reminder: null,
        ),
        active('Gym', 300000, BillingPeriod.monthly, plus(1), today: h),
        trial('Duolingo', 60000, h, plus(1), today: h),
      ]) {
        await repo.add(s);
      }

      final rows = await db.select(db.subscriptions).get();
      expect(rows, hasLength(6));
      expect(
        SubscriptionDto.fromRow(rows.singleWhere((r) => r.name == 'iCloud'))
            .toCreateJson(),
        containsPair('reminderDaysBefore', null),
      );
      expect(await violationsOfAllRows(), isEmpty);
    });

    test('AT-04 … AT-13: tambah, ubah, trial, konversi, roll-forward '
        '(BR-03, BR-04, BR-06, BR-08)', () async {
      final today = DateTime.utc(2026, 11, 20);

      // AT-04: empat siklus, pengingat bawaan 3 hari.
      final spotify = await repo.add(
        active(
          'Spotify',
          10000,
          BillingPeriod.weekly,
          DateTime.utc(2026, 11, 25),
          today: today,
          categoryId: musik,
        ),
      );
      var netflix = await repo.add(
        active(
          'Netflix',
          54990,
          BillingPeriod.monthly,
          DateTime.utc(2026, 11, 30),
          today: today,
        ),
      );
      await repo.add(
        active(
          'Xbox Game Pass',
          150000,
          BillingPeriod.quarterly,
          DateTime.utc(2026, 12, 15),
          today: today,
          categoryId: hiburan,
        ),
      );
      await repo.add(
        active(
          'Domain Web',
          1200000,
          BillingPeriod.yearly,
          DateTime.utc(2027, 1, 10),
          today: today,
          categoryId: produktivitas,
        ),
      );

      // AT-06: biaya Netflix 65.000.
      netflix = await repo.update(netflix.copyWith(priceIdr: 65000));

      // AT-07a: YouTube Premium. AT-10: pengingat 7 hari (bulanan, boleh).
      final youtube = await repo.add(
        active(
          'YouTube Premium',
          59000,
          BillingPeriod.monthly,
          DateTime.utc(2026, 12, 15),
          today: today,
        ),
      );
      await repo.update(youtube.copyWith(reminderDaysBefore: () => 7));

      // AT-09: Netflix 5 Des, lalu mingguan 26 Nov (anchor dihitung ulang).
      for (final (date, period) in [
        (DateTime.utc(2026, 12, 5), BillingPeriod.monthly),
        (DateTime.utc(2026, 11, 26), BillingPeriod.weekly),
      ]) {
        final anchor = BillingDateCalculator.anchorOf(date, period);
        netflix = await repo.update(
          netflix.copyWith(
            nextPaymentDate: date,
            billingPeriod: period,
            billingDay: anchor.billingDay,
            billingMonth: () => anchor.billingMonth,
          ),
        );
      }

      // AT-11: trial Canva 20–25 Nov, Rp95.000 setelah trial.
      final canva = await repo.add(
        trial('Canva', 95000, today, DateTime.utc(2026, 11, 25), today: today),
      );
      expect(await violationsOfAllRows(), isEmpty, reason: 'sebelum AT-13');

      // AT-13: dibuka 26 Nov → Canva dikonversi (BR-06), Spotify roll-forward
      // (BR-03), seperti rutinitas harian.
      final day13 = DateTime.utc(2026, 11, 26);
      await repo.update(TrialResolver.convertIfEnded(canva, today: day13));
      await repo.update(
        BillingDateCalculator.rollForward(spotify, today: day13),
      );

      final rows = await db.select(db.subscriptions).get();
      final converted = rows.singleWhere((r) => r.name == 'Canva');
      expect(converted.status, SubscriptionStatus.active);
      expect(converted.isConverted, isTrue);
      expect(rows.singleWhere((r) => r.name == 'Netflix').billingMonth, isNull);
      expect(await violationsOfAllRows(), isEmpty, reason: 'setelah AT-13');
    });

    test('trial dibatalkan (US-12 AC4): CANCELLED dengan kolom trial '
        'diterima', () async {
      final today = DateTime.utc(2026, 12, 10);
      final saved = await repo.add(
        trial(
          'Disney+',
          39000,
          today,
          DateTime.utc(2026, 12, 17),
          today: today,
        ),
      );
      await repo.update(TrialResolver.cancel(saved, today: today));

      expect(await violationsOfAllRows(), isEmpty);
    });

    test('baris lama yang menyimpang (WEEKLY + 7, ditulis langsung ke Drift) '
        'ditolak server → nanti menjadi failed (7.4.8)', () async {
      await db
          .into(db.subscriptions)
          .insert(
            SubscriptionsCompanion.insert(
              name: 'Lama',
              priceIdr: 10000,
              billingPeriod: BillingPeriod.weekly,
              billingDay: 1,
              nextPaymentDate: '2026-12-14',
              status: SubscriptionStatus.active,
              statusChangedAt: '2026-12-01',
              reminderDaysBefore: const Value(7),
              createdAt: DateTime(2026),
              updatedAt: DateTime(2026),
            ),
          );

      expect(await violationsOfAllRows(), {
        'Lama (POST)': {'reminderDaysBefore': reminderWeekly},
        'Lama (PUT)': {'reminderDaysBefore': reminderWeekly},
      });
    });
  });
}
