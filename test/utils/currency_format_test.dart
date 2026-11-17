import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/config/app_constants.dart';
import 'package:subscription_tracker/utils/currency_format.dart';

void main() {
  group('formatIdr', () {
    test('memakai Rp tanpa spasi, titik ribuan, tanpa desimal', () {
      // BR-12.
      expect(formatIdr(54990), 'Rp54.990');
    });

    test('nominal kecil dan besar', () {
      // BR-12.
      expect(formatIdr(0), 'Rp0');
      expect(formatIdr(1), 'Rp1');
      expect(formatIdr(999), 'Rp999');
      expect(formatIdr(1000), 'Rp1.000');
      expect(formatIdr(100000000), 'Rp100.000.000');
    });
  });

  group('formatIdrInput', () {
    test('titik ribuan tanpa Rp, bisa dibaca lagi oleh parseIdr', () {
      // BR-08, BR-12: isi awal kolom biaya di form ubah.
      expect(formatIdrInput(1), '1');
      expect(formatIdrInput(999), '999');
      expect(formatIdrInput(54990), '54.990');
      expect(formatIdrInput(100000000), '100.000.000');
      for (final value in [1, 999, 1000, 54990, 100000000]) {
        expect(parseIdr(formatIdrInput(value)), value);
      }
    });
  });

  group('parseIdr', () {
    test('titik ribuan dibuang', () {
      // BR-08: "54.990" disimpan sebagai 54990.
      expect(parseIdr('54.990'), 54990);
      expect(parseIdr('1.000.000'), 1000000);
      expect(parseIdr('100.000.000'), 100000000);
    });

    test('angka tanpa titik diterima', () {
      // BR-08.
      expect(parseIdr('54990'), 54990);
      expect(parseIdr('1'), 1);
      expect(parseIdr('0'), 0);
    });

    test('spasi di awal dan akhir diabaikan', () {
      // BR-08.
      expect(parseIdr('  54.990 '), 54990);
    });

    test('format yang salah menghasilkan null', () {
      // BR-08: bukan bilangan bulat rupiah.
      for (final input in [
        '',
        '   ',
        'abc',
        '5.4990', // titik tidak tiap 3 digit
        '54.99',
        '.990',
        '54.990.',
        '1..000',
        '54,990', // koma
        '54.990,00', // desimal
        '54990.5',
        '-5',
        '+5',
        'Rp54.990', // awalan Rp ditolak; kolom form memakai prefix tetap
        'Rp 54.990',
        '54 990',
        '١٢٣', // digit non-ASCII
      ]) {
        expect(parseIdr(input), isNull, reason: input);
      }
    });

    test('angka di luar jangkauan int menghasilkan null', () {
      expect(parseIdr('99999999999999999999999'), isNull);
    });
  });

  group('validateIdr', () {
    test('kosong ditolak', () {
      // BR-08, US-02 AC1.
      expect(validateIdr(null), 'Biaya wajib diisi');
      expect(validateIdr(''), 'Biaya wajib diisi');
      expect(validateIdr('  '), 'Biaya wajib diisi');
    });

    test('bukan angka bulat ditolak', () {
      // BR-08, US-02 AC3.
      expect(validateIdr('abc'), 'Masukkan angka bulat, contoh 54.990');
      expect(validateIdr('54,990'), 'Masukkan angka bulat, contoh 54.990');
      expect(validateIdr('-5'), 'Masukkan angka bulat, contoh 54.990');
    });

    test('nol ditolak, satu rupiah diterima', () {
      // BR-08: batas bawah 1 (US-02 AC3: biaya ≤ 0 ditolak).
      expect(validateIdr('0'), 'Minimal Rp1');
      expect(validateIdr('${minPriceIdr - 1}'), 'Minimal Rp1');
      expect(validateIdr('$minPriceIdr'), isNull);
    });

    test('100.000.000 diterima, lebih dari itu ditolak', () {
      // BR-08: batas atas 100.000.000 (US-02 AC3).
      expect(validateIdr('100.000.000'), isNull);
      expect(validateIdr('$maxPriceIdr'), isNull);
      expect(validateIdr('100.000.001'), 'Maksimal Rp100.000.000');
      expect(validateIdr('99999999999999999999999'), 'Maksimal Rp100.000.000');
    });

    test('nominal valid diterima', () {
      // BR-08.
      expect(validateIdr('54.990'), isNull);
      expect(validateIdr(' 54990 '), isNull);
    });
  });
}
