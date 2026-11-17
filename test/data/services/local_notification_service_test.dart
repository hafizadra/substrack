import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/services/local_notification_service.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  group('reminderDateTime — BR-04: pukul 09.00 waktu setempat', () {
    test('Asia/Jakarta (WIB, UTC+7): 09.00 WIB = 02.00 UTC', () {
      final at = reminderDateTime(
        DateTime.utc(2026, 12, 12),
        tz.getLocation('Asia/Jakarta'),
      );

      expect(
        (at.year, at.month, at.day, at.hour, at.minute),
        (2026, 12, 12, 9, 0),
      );
      expect(at.toUtc(), DateTime.utc(2026, 12, 12, 2));
    });

    test('Asia/Jayapura (WIT, UTC+9): 09.00 WIT = 00.00 UTC', () {
      final at = reminderDateTime(
        DateTime.utc(2026, 12, 12),
        tz.getLocation('Asia/Jayapura'),
      );

      expect(at.toUtc(), DateTime.utc(2026, 12, 12, 0));
    });

    test('zona dengan jam musim panas: tetap 09.00 lokal sebelum dan '
        'sesudah pergantian', () {
      final newYork = tz.getLocation('America/New_York');
      // Jam musim panas AS 2027 mulai 14 Maret.
      final before = reminderDateTime(DateTime.utc(2027, 3, 13), newYork);
      final after = reminderDateTime(DateTime.utc(2027, 3, 15), newYork);

      expect(before.hour, 9);
      expect(after.hour, 9);
      expect(before.toUtc(), DateTime.utc(2027, 3, 13, 14)); // UTC-5
      expect(after.toUtc(), DateTime.utc(2027, 3, 15, 13)); // UTC-4
    });

    test('tanggal yang masih punya jam ditolak', () {
      expect(
        () => reminderDateTime(
          DateTime(2026, 12, 12, 9),
          tz.getLocation('Asia/Jakarta'),
        ),
        throwsArgumentError,
      );
    });
  });

  group(
    'scheduleModeFor — BR-07: exact bila diizinkan, selain itu inexact',
    () {
      test('izin exact alarm ada → exactAllowWhileIdle', () {
        expect(
          scheduleModeFor(canScheduleExact: true),
          AndroidScheduleMode.exactAllowWhileIdle,
        );
      });

      test('izin exact alarm tidak ada → inexactAllowWhileIdle', () {
        expect(
          scheduleModeFor(canScheduleExact: false),
          AndroidScheduleMode.inexactAllowWhileIdle,
        );
      });
    },
  );

  group('resolveLocation — zona waktu perangkat', () {
    test('nama yang dikenal dipakai apa adanya', () {
      final location = resolveLocation(
        'Asia/Makassar',
        const Duration(hours: 8),
      );

      expect(location.name, 'Asia/Makassar');
    });

    test('nama tidak dikenal → offset perangkat, bukan UTC', () {
      final location = resolveLocation(
        'Mars/Olympus',
        const Duration(hours: 7),
      );
      final at = reminderDateTime(DateTime.utc(2026, 12, 12), location);

      expect(at.hour, 9);
      expect(at.toUtc(), DateTime.utc(2026, 12, 12, 2));
    });
  });
}
