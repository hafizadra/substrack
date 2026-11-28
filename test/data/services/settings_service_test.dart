import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subscription_tracker/data/services/settings_service.dart';

import '../../helpers/test_providers.dart';

void main() {
  const key = SettingsService.defaultReminderDaysKey;
  final service = SettingsService();

  setUp(() => setTestSharedPreferences({}));

  Future<int?> stored() async =>
      (await SharedPreferences.getInstance()).getInt(key);

  group('defaultReminderDays (tugas 6.4b)', () {
    // BR-04: bawaan 3 hari.
    test('belum pernah diatur → 3', () async {
      expect(await service.defaultReminderDays(), 3);
    });

    test('0 dibaca sebagai mati (null)', () async {
      setTestSharedPreferences({key: 0});
      expect(await service.defaultReminderDays(), isNull);
    });

    // BR-04: hanya 1, 3, 7 atau mati.
    test('nilai tersimpan yang bukan pilihan BR-04 → 3', () async {
      for (final value in [2, 5, 14, -1]) {
        setTestSharedPreferences({key: value});
        expect(await service.defaultReminderDays(), 3, reason: '$value');
      }
    });
  });

  group('setDefaultReminderDays (tugas 6.4b)', () {
    test('1, 3, 7 disimpan apa adanya lalu terbaca lagi', () async {
      for (final days in [1, 3, 7]) {
        await service.setDefaultReminderDays(days);
        expect(await stored(), days);
        expect(await service.defaultReminderDays(), days);
      }
    });

    test('mati disimpan sebagai 0 lalu terbaca sebagai null', () async {
      await service.setDefaultReminderDays(null);

      expect(await stored(), 0);
      expect(await service.defaultReminderDays(), isNull);
    });

    // BR-04: pilihan di luar 1, 3, 7 ditolak dan tidak disimpan.
    test('nilai yang bukan pilihan ditolak', () async {
      for (final days in [0, 2, 5]) {
        await expectLater(
          service.setDefaultReminderDays(days),
          throwsArgumentError,
        );
      }
      expect(await stored(), isNull);
    });
  });

  group('penanda langganan pertama (tugas 7.5b)', () {
    const flagKey = SettingsService.hasSavedSubscriptionKey;

    test('belum pernah diisi → false', () async {
      expect(await service.hasSavedSubscription(), isFalse);
    });

    test('markSubscriptionSaved menyimpan true lalu terbaca lagi', () async {
      await service.markSubscriptionSaved();

      expect((await SharedPreferences.getInstance()).getBool(flagKey), isTrue);
      expect(await service.hasSavedSubscription(), isTrue);
    });
  });
}
