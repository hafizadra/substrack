import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/utils/currency_format.dart';
import 'package:subscription_tracker/utils/thousands_separator_input_formatter.dart';

const _formatter = ThousandsSeparatorInputFormatter();

/// Nilai dengan kursor di [cursor] (bawaan: di akhir teks).
TextEditingValue _value(String text, [int? cursor]) => TextEditingValue(
  text: text,
  selection: TextSelection.collapsed(offset: cursor ?? text.length),
);

/// Hasil format seolah [text] baru saja diketik/ditempel dari kolom kosong.
String _format(String text) =>
    _formatter.formatEditUpdate(TextEditingValue.empty, _value(text)).text;

void main() {
  group('format', () {
    // BR-08: input boleh memakai titik ribuan.
    test('titik tiap 3 digit dari kanan', () {
      expect(_format('1'), '1');
      expect(_format('999'), '999');
      expect(_format('1000'), '1.000');
      expect(_format('400000'), '400.000');
      expect(_format('54990'), '54.990');
      expect(_format('100000000'), '100.000.000');
    });

    test('teks kosong tetap kosong', () {
      final result = _formatter.formatEditUpdate(_value('5'), _value(''));
      expect(result.text, '');
      expect(result.selection.baseOffset, 0);
    });

    test('karakter selain digit dibuang', () {
      expect(_format('12,5'), '125');
      expect(_format('Rp54.990'), '54.990');
      expect(_format('-5'), '5');
      expect(_format('abc'), '');
      expect(_format('1.0.0.0'), '1.000');
    });

    test('nol di depan dibuang, kecuali angkanya 0', () {
      expect(_format('0'), '0');
      expect(_format('000'), '0');
      expect(_format('007'), '7');
      expect(_format('0001000'), '1.000');
    });
  });

  group('posisi kursor', () {
    test('mengetik di akhir: kursor di akhir', () {
      final result = _formatter.formatEditUpdate(
        _value('400.00'),
        _value('400.000'),
      );
      expect(result.text, '400.000');
      expect(result.selection.baseOffset, 7);
    });

    test('menyisipkan di tengah: kursor tetap setelah digit yang diketik', () {
      // "1.2|34" + "5" → "1.25|34" → "12.5|34".
      final result = _formatter.formatEditUpdate(
        _value('1.234', 3),
        _value('1.2534', 4),
      );
      expect(result.text, '12.534');
      expect(result.selection.baseOffset, 4);
    });

    test('menghapus digit di tengah', () {
      // "12.5|34" backspace → "12.|34" → "1.2|34".
      final result = _formatter.formatEditUpdate(
        _value('12.534', 4),
        _value('12.34', 3),
      );
      expect(result.text, '1.234');
      expect(result.selection.baseOffset, 3);
    });

    test('backspace di belakang titik menghapus digit di kirinya', () {
      // "400.|000" backspace → "40|.000".
      final result = _formatter.formatEditUpdate(
        _value('400.000', 4),
        _value('400000', 3),
      );
      expect(result.text, '40.000');
      expect(result.selection.baseOffset, 2);
    });

    test('backspace di belakang titik pertama', () {
      // "1.|000" backspace → "|000" → nol di depan dibuang → "0".
      final result = _formatter.formatEditUpdate(
        _value('1.000', 2),
        _value('1000', 1),
      );
      expect(result.text, '0');
      expect(result.selection.baseOffset, 0);
    });

    test('menghapus seleksi beberapa karakter', () {
      // Seleksi "2.34" di "1.234.567" dihapus → "1.|567" → "1|.567".
      final result = _formatter.formatEditUpdate(
        const TextEditingValue(
          text: '1.234.567',
          selection: TextSelection(baseOffset: 2, extentOffset: 6),
        ),
        _value('1.567', 2),
      );
      expect(result.text, '1.567');
      expect(result.selection.baseOffset, 1);
    });

    test('nol di depan dibuang tanpa menggeser kursor ke luar teks', () {
      // "0" lalu ketik "5" → "05|" → "5|".
      final result = _formatter.formatEditUpdate(_value('0'), _value('05'));
      expect(result.text, '5');
      expect(result.selection.baseOffset, 1);
    });
  });

  group('hasil lolos parseIdr dan validateIdr (BR-08)', () {
    test('angka hasil format sama dengan digit masukannya', () {
      for (final input in [
        '1',
        '999',
        '1000',
        '54990',
        '400000',
        '100000000',
      ]) {
        final formatted = _format(input);
        expect(parseIdr(formatted), int.parse(input), reason: formatted);
        expect(validateIdr(formatted), isNull, reason: formatted);
      }
    });

    test('format tidak pernah ditolak sebagai "bukan angka bulat"', () {
      for (final input in ['0', '12,5', 'Rp54.990', '-5', '007', '1.0.0.0']) {
        expect(
          validateIdr(_format(input)),
          isNot('Masukkan angka bulat, contoh 54.990'),
          reason: input,
        );
      }
    });

    test('0 tetap ditolak dengan pesan minimal', () {
      expect(validateIdr(_format('0')), 'Minimal Rp1');
    });

    test('di atas batas ditolak dengan pesan maksimal', () {
      expect(validateIdr(_format('100000001')), 'Maksimal Rp100.000.000');
    });

    test('melampaui jangkauan int tetap pesan maksimal', () {
      // 25 digit, jauh di atas int 64-bit (19 digit).
      final formatted = _format('9' * 25);
      expect(parseIdr(formatted), isNull);
      expect(validateIdr(formatted), 'Maksimal Rp100.000.000');
    });
  });
}
