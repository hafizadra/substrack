import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/utils/date_format.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('formatDate', () {
    test('format "12 Des 2026"', () {
      // BR-12.
      expect(formatDate(DateTime.utc(2026, 12, 12)), '12 Des 2026');
    });

    test('hari satu digit tanpa nol di depan', () {
      // BR-12.
      expect(formatDate(DateTime.utc(2027, 1, 5)), '5 Jan 2027');
    });

    test('singkatan semua bulan dalam bahasa Indonesia', () {
      // BR-12.
      const expected = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'Mei',
        'Jun',
        'Jul',
        'Agu',
        'Sep',
        'Okt',
        'Nov',
        'Des',
      ];
      for (var month = 1; month <= 12; month++) {
        expect(
          formatDate(DateTime.utc(2026, month, 1)),
          '1 ${expected[month - 1]} 2026',
        );
      }
    });
  });

  group('daysUntil', () {
    final today = DateTime.utc(2026, 11, 17);

    test('hari ini, masa depan, dan masa lalu', () {
      expect(daysUntil(today, today: today), 0);
      expect(daysUntil(DateTime.utc(2026, 11, 20), today: today), 3);
      expect(daysUntil(DateTime.utc(2026, 11, 10), today: today), -7);
    });

    test('lintas bulan, tahun, dan 29 Februari', () {
      expect(
        daysUntil(DateTime.utc(2027, 1, 1), today: DateTime.utc(2026, 12, 31)),
        1,
      );
      expect(
        daysUntil(DateTime.utc(2028, 3, 1), today: DateTime.utc(2028, 2, 28)),
        2,
      );
      expect(daysUntil(DateTime.utc(2027, 11, 17), today: today), 365);
    });

    test('tanggal yang bukan dateOnly melempar ArgumentError', () {
      expect(
        () => daysUntil(DateTime(2026, 11, 20), today: today),
        throwsArgumentError,
      );
      expect(
        () => daysUntil(today, today: DateTime.utc(2026, 11, 17, 9)),
        throwsArgumentError,
      );
    });
  });

  group('formatRemainingDays', () {
    final today = DateTime.utc(2026, 11, 17);

    String label(DateTime date) => formatRemainingDays(date, today: today);

    test('"Hari ini" dan "Besok"', () {
      // BR-12.
      expect(label(today), 'Hari ini');
      expect(label(DateTime.utc(2026, 11, 18)), 'Besok');
    });

    test('"X hari lagi" mulai 2 hari', () {
      // BR-12.
      expect(label(DateTime.utc(2026, 11, 19)), '2 hari lagi');
      expect(label(DateTime.utc(2026, 12, 17)), '30 hari lagi');
    });

    test('tanggal lewat: "Kemarin" dan "Lewat X hari"', () {
      // BR-12 (keputusan 1.6): langganan PAUSED/CANCELLED bisa punya
      // tanggal lama, jadi label tidak boleh melempar error.
      expect(label(DateTime.utc(2026, 11, 16)), 'Kemarin');
      expect(label(DateTime.utc(2026, 11, 15)), 'Lewat 2 hari');
      expect(label(DateTime.utc(2026, 10, 17)), 'Lewat 31 hari');
    });

    test('tanggal yang bukan dateOnly melempar ArgumentError', () {
      expect(
        () => formatRemainingDays(DateTime(2026, 11, 18), today: today),
        throwsArgumentError,
      );
    });
  });
}
