import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/api/subscription_dto.dart';
import 'package:subscription_tracker/data/services/sync_content.dart';

import '../../fakes/subscription_examples.dart';

// Tugas B.3.3: pembanding "isi sama" untuk 409 dan POST 200
// (architecture.md 7.4.4 no. 2).

void main() {
  /// Contoh trial server dengan id, clientRef, dan version. Contoh server
  /// tidak memuat kunci yang null, sedangkan jawaban server selalu memuatnya.
  Map<String, Object?> base() => {
    for (final key in SubscriptionDto.dataKeys) key: null,
    'isConverted': false,
    ...jsonDecode(exampleTrial) as Map<String, Object?>,
    'id': 7,
    'clientRef': 'ref-a',
    'version': 0,
  };

  SubscriptionDto dto(Map<String, Object?> json) =>
      SubscriptionDto.fromJson(json);

  test('remoteId, clientRef, version, dan timestamp tidak dibandingkan '
      '(SY-5)', () {
    final other = dto({
      ...base(),
      'id': 8,
      'clientRef': 'ref-b',
      'version': 5,
      'createdAt': '2026-12-10T09:00:00Z',
    });

    expect(hasSameContent(dto(base()), other), isTrue);
    expect(dto(base()) == other, isFalse);
  });

  final changed = <String, Object?>{
    'name': 'Spotify Duo',
    'priceIdr': 69990,
    'billingPeriod': 'QUARTERLY',
    'billingDay': 30,
    'billingMonth': 3,
    'nextPaymentDate': '2027-01-31',
    'status': 'ACTIVE',
    'statusChangedAt': '2026-12-02',
    'categoryId': 3,
    'catalogServiceId': 10,
    'reminderDaysBefore': null,
    'trialStartDate': '2026-12-02',
    'trialEndDate': '2027-01-01',
    'priceAfterTrialIdr': 69990,
    'isConverted': true,
  };

  test('daftar kolom yang diuji sama dengan dataKeys', () {
    expect(changed.keys, SubscriptionDto.dataKeys);
  });

  for (final MapEntry(:key, :value) in changed.entries) {
    test('$key berbeda → isi beda (SY-6)', () {
      expect(
        hasSameContent(dto(base()), dto({...base(), key: value})),
        isFalse,
      );
    });
  }

  test('nama dibandingkan setelah trim Java (R4 no. 7)', () {
    final padded = dto({...base(), 'name': '\u0007Spotify\u0001 '});

    expect(hasSameContent(dto(base()), padded), isTrue);
    expect(hasSameContent(dto(base()), padded, exact: true), isFalse);
  });

  test('javaTrim membuang karakter ≤ U+0020, tidak spasi Unicode lain', () {
    expect(javaTrim('\t\n Netflix \u0000'), 'Netflix');
    expect(javaTrim(' Netflix'), ' Netflix');
    expect(javaTrim('   '), '');
  });
}
