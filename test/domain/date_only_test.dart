import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/date_only.dart';

void main() {
  group('dateOnly', () {
    test('membuang jam dan menghasilkan UTC 00:00', () {
      final result = dateOnly(DateTime(2027, 1, 31, 23, 59, 59, 999, 999));

      expect(result, DateTime.utc(2027, 1, 31));
      expect(result.isUtc, isTrue);
    });

    test('memakai tahun/bulan/hari lokal, bukan hasil konversi ke UTC', () {
      // 00:30 lokal tetap tanggal 1 Feb walaupun di UTC masih 31 Jan (WIB).
      expect(dateOnly(DateTime(2027, 2, 1, 0, 30)), DateTime.utc(2027, 2, 1));
    });

    test('input UTC tetap di tanggal yang sama', () {
      expect(
        dateOnly(DateTime.utc(2028, 2, 29, 18)),
        DateTime.utc(2028, 2, 29),
      );
    });

    test('hasilnya selalu lolos isDateOnly', () {
      expect(isDateOnly(dateOnly(DateTime(2026, 12, 12, 9))), isTrue);
    });
  });

  group('isDateOnly', () {
    test('true untuk DateTime.utc tanpa jam', () {
      expect(isDateOnly(DateTime.utc(2026, 12, 12)), isTrue);
    });

    test('false untuk DateTime lokal walaupun jam 00:00', () {
      expect(isDateOnly(DateTime(2026, 12, 12)), isFalse);
    });

    test('false bila ada komponen jam sekecil apa pun', () {
      expect(isDateOnly(DateTime.utc(2026, 12, 12, 1)), isFalse);
      expect(isDateOnly(DateTime.utc(2026, 12, 12, 0, 1)), isFalse);
      expect(isDateOnly(DateTime.utc(2026, 12, 12, 0, 0, 1)), isFalse);
      expect(isDateOnly(DateTime.utc(2026, 12, 12, 0, 0, 0, 1)), isFalse);
      expect(isDateOnly(DateTime.utc(2026, 12, 12, 0, 0, 0, 0, 1)), isFalse);
    });
  });
}
