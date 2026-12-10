import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/api/subscription_dto.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

import '../../fakes/subscription_examples.dart';

// Tugas B.3.2: SubscriptionDto (architecture.md 7.4.1, R4 no. 5 dan 6).
// Contoh body berasal dari SubscriptionExamples.java di substrack-api.

/// Kunci yang selalu ditulis server (Jackson tanpa pengaturan inklusi):
/// semua kolom data, termasuk yang bernilai null.
Map<String, Object?> _withAllDataKeys(Map<String, Object?> body) => {
  for (final key in SubscriptionDto.dataKeys)
    key: key == 'isConverted' ? false : null,
  ...body,
};

/// Jawaban server untuk contoh body [example]: kolom yang tidak ada di
/// contoh bernilai null, ditambah kolom milik server.
Map<String, Object?> _serverResponse(
  String example, {
  int id = 41,
  String clientRef = 'srvRef_0123456789abcd',
  int version = 0,
}) {
  final body = Map<String, Object?>.from(
    jsonDecode(example) as Map<String, Object?>,
  )..remove('version');
  return {
    'id': id,
    'clientRef': clientRef,
    ..._withAllDataKeys(body),
    'version': version,
    'createdAt': '2026-12-08T09:15:30.123Z',
    'updatedAt': '2026-12-08T09:15:30.123Z',
  };
}

void main() {
  group('contoh SubscriptionExamples bolak-balik', () {
    for (final MapEntry(key: label, value: example) in createExamples.entries) {
      test('$label: jawaban server → DTO → body POST sama dengan contoh, '
          'kolom lain null eksplisit', () {
        final dto = SubscriptionDto.fromJson(
          _serverResponse(example, clientRef: 'ref-$label'),
        );

        final body = dto.toCreateJson();

        expect(body, {
          'clientRef': 'ref-$label',
          ..._withAllDataKeys(jsonDecode(example) as Map<String, Object?>),
        });
        // Tanpa id dan version: milik server.
        expect(body.keys, ['clientRef', ...SubscriptionDto.dataKeys]);
        expect(dto.remoteId, 41);
        expect(dto.version, 0);
      });
    }

    test('UBAH: jawaban server → DTO → body PUT sama dengan contoh', () {
      final dto = SubscriptionDto.fromJson(
        _serverResponse(exampleUbah, version: 0),
      );

      final body = dto.toUpdateJson();

      expect(body, _withAllDataKeys(jsonDecode(exampleUbah)));
      // Server mengabaikan clientRef di PUT, jadi tidak dikirim.
      expect(body.keys, [...SubscriptionDto.dataKeys, 'version']);
    });

    test('nilai contoh terbaca dengan tipe dan enum yang benar', () {
      final trial = SubscriptionDto.fromJson(_serverResponse(exampleTrial));
      final yearly = SubscriptionDto.fromJson(_serverResponse(exampleTahunan));

      expect(trial.status, SubscriptionStatus.trial);
      expect(trial.billingPeriod, BillingPeriod.monthly);
      expect(trial.trialStartDate, '2026-12-01');
      expect(trial.trialEndDate, '2026-12-31');
      expect(trial.priceAfterTrialIdr, 59990);
      expect(trial.billingMonth, isNull);
      expect(yearly.billingPeriod, BillingPeriod.yearly);
      expect(yearly.billingMonth, 3);
      expect(yearly.reminderDaysBefore, 7);
      expect(yearly.isConverted, isFalse);
    });
  });

  group('JSON keluar', () {
    SubscriptionDto dto({int? reminderDaysBefore = 3}) => SubscriptionDto(
      clientRef: 'abc',
      name: 'iCloud',
      priceIdr: 15000,
      billingPeriod: BillingPeriod.quarterly,
      billingDay: 20,
      nextPaymentDate: '2026-12-20',
      status: SubscriptionStatus.paused,
      statusChangedAt: '2026-12-10',
      reminderDaysBefore: reminderDaysBefore,
      isConverted: false,
    );

    test('pengingat mati dikirim sebagai "reminderDaysBefore": null '
        '(R4 no. 5, BR-04)', () {
      final body = dto(reminderDaysBefore: null).toCreateJson();

      expect(body.containsKey('reminderDaysBefore'), isTrue);
      expect(body['reminderDaysBefore'], isNull);
      // Tetap ada setelah di-encode, tidak dibuang encoder.
      expect(jsonEncode(body), contains('"reminderDaysBefore":null'));
    });

    test('enum huruf besar (R4 no. 6)', () {
      final body = dto().toCreateJson();

      expect(body['billingPeriod'], 'QUARTERLY');
      expect(body['status'], 'PAUSED');
    });

    test('toUpdateJson tanpa version → StateError', () {
      expect(() => dto().toUpdateJson(), throwsStateError);
    });
  });

  group('Drift ⇄ DTO ⇄ JSON', () {
    late AppDatabase db;
    late AppDatabase other;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      other = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
      await other.close();
    });

    final created = DateTime(2026, 12, 1, 8);

    /// Satu baris per status dan per siklus, dengan kolom opsional terisi
    /// dan kosong bergantian.
    final rows = <String, SubscriptionsCompanion>{
      for (final status in SubscriptionStatus.values)
        'status ${status.name}': SubscriptionsCompanion.insert(
          name: 'Status ${status.name}',
          priceIdr: 59990,
          billingPeriod: BillingPeriod.monthly,
          billingDay: 31,
          nextPaymentDate: '2026-12-31',
          status: status,
          statusChangedAt: '2026-12-01',
          categoryId: const Value(2),
          catalogServiceId: const Value(9),
          reminderDaysBefore: const Value(1),
          trialStartDate: const Value('2026-12-01'),
          trialEndDate: const Value('2026-12-31'),
          priceAfterTrialIdr: const Value(59990),
          isConverted: Value(status == SubscriptionStatus.active),
          createdAt: created,
          updatedAt: created,
        ),
      for (final period in BillingPeriod.values)
        'siklus ${period.name}': SubscriptionsCompanion.insert(
          name: 'Siklus ${period.name}',
          priceIdr: 100000000,
          billingPeriod: period,
          billingDay: 29,
          billingMonth: Value(period == BillingPeriod.yearly ? 2 : null),
          nextPaymentDate: '2028-02-29',
          status: SubscriptionStatus.active,
          statusChangedAt: '2026-12-10',
          reminderDaysBefore: const Value(null),
          createdAt: created,
          updatedAt: created,
        ),
    };

    for (final MapEntry(key: label, value: companion) in rows.entries) {
      test(
        '$label: Drift huruf kecil → JSON huruf besar → Drift sama',
        () async {
          final id = await db.into(db.subscriptions).insert(companion);
          await (db.update(
            db.subscriptions,
          )..where((s) => s.id.equals(id))).write(
            const SubscriptionsCompanion(
              remoteId: Value(77),
              remoteVersion: Value(4),
            ),
          );
          final row = await (db.select(
            db.subscriptions,
          )..where((s) => s.id.equals(id))).getSingle();
          final stored = await db
              .customSelect(
                'SELECT status, billing_period FROM subscriptions WHERE id = ?',
                variables: [Variable.withInt(id)],
              )
              .getSingle();

          final dto = SubscriptionDto.fromRow(row);
          final body = dto.toCreateJson();
          // Lewat teks JSON sungguhan, seperti di jaringan.
          final response = jsonDecode(
            jsonEncode({
              'id': dto.remoteId,
              ...body,
              'version': dto.version,
              'createdAt': '2026-12-01T01:00:00Z',
              'updatedAt': '2026-12-01T01:00:00Z',
            }),
          );
          final back = SubscriptionDto.fromJson(response);
          final newId = await other
              .into(other.subscriptions)
              .insert(
                back.toCompanion().copyWith(
                  createdAt: Value(created),
                  updatedAt: Value(created),
                ),
              );
          final copy = await (other.select(
            other.subscriptions,
          )..where((s) => s.id.equals(newId))).getSingle();

          expect(stored.read<String>('status'), row.status.name);
          expect(stored.read<String>('billing_period'), row.billingPeriod.name);
          expect(body['status'], row.status.name.toUpperCase());
          expect(body['billingPeriod'], row.billingPeriod.name.toUpperCase());
          expect(back, dto);
          expect(SubscriptionDto.fromRow(copy), dto);
          expect(copy.remoteId, 77);
          expect(copy.remoteVersion, 4);
          expect(copy.clientRef, row.clientRef);
        },
      );
    }

    test('baris belum terkirim: remoteId dan version null', () async {
      final id = await db.into(db.subscriptions).insert(rows.values.first);
      final row = await (db.select(
        db.subscriptions,
      )..where((s) => s.id.equals(id))).getSingle();

      final dto = SubscriptionDto.fromRow(row);

      expect(dto.remoteId, isNull);
      expect(dto.version, isNull);
      expect(dto.clientRef, row.clientRef);
      expect(dto.toCreateJson()['clientRef'], row.clientRef);
    });
  });

  group('fromJson ketat', () {
    Map<String, Object?> valid() => _serverResponse(exampleTrial);

    test('kunci tambahan (createdAt, userId, kunci baru) diabaikan', () {
      final json = {...valid(), 'userId': 9, 'kolomBaru': 'x'};

      expect(SubscriptionDto.fromJson(json).name, 'Spotify');
    });

    final broken = <String, Map<String, Object?> Function()>{
      'kunci id hilang': () => valid()..remove('id'),
      'kunci version hilang': () => valid()..remove('version'),
      'kunci reminderDaysBefore (boleh null) hilang': () =>
          valid()..remove('reminderDaysBefore'),
      'kunci billingMonth (boleh null) hilang': () =>
          valid()..remove('billingMonth'),
      'harga teks "59990"': () => {...valid(), 'priceIdr': '59990'},
      'harga pecahan 59990.0': () => {...valid(), 'priceIdr': 59990.0},
      'version pecahan': () => {...valid(), 'version': 1.5},
      'status huruf kecil': () => {...valid(), 'status': 'trial'},
      'status tidak dikenal': () => {...valid(), 'status': 'ARCHIVED'},
      'billingPeriod null': () => {...valid(), 'billingPeriod': null},
      'name null': () => {...valid(), 'name': null},
      'tanggal tidak ada 2026-02-30': () => {
        ...valid(),
        'nextPaymentDate': '2026-02-30',
      },
      'tanggal dengan jam': () => {
        ...valid(),
        'statusChangedAt': '2026-12-01T00:00:00Z',
      },
      'tanggal trial format lain': () => {
        ...valid(),
        'trialEndDate': '31/12/2026',
      },
      'isConverted null': () => {...valid(), 'isConverted': null},
      'isConverted teks': () => {...valid(), 'isConverted': 'false'},
    };

    for (final MapEntry(key: label, value: json) in broken.entries) {
      test('$label → FormatException', () {
        expect(
          () => SubscriptionDto.fromJson(json()),
          throwsA(isA<FormatException>()),
        );
      });
    }

    for (final body in <Object?>[null, 'Netflix', 42, <Object?>[]]) {
      test('body bukan objek ($body) → FormatException', () {
        expect(
          () => SubscriptionDto.fromJson(body),
          throwsA(isA<FormatException>()),
        );
      });
    }
  });
}
