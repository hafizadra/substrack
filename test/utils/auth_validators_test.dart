import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/utils/auth_validators.dart';

// US-01, tugas B.2.5: validasi form Masuk di HP sebelum request.
void main() {
  group('validateEmail (format longgar)', () {
    test('kosong atau hanya spasi → wajib diisi', () {
      expect(validateEmail(null), 'Email wajib diisi');
      expect(validateEmail(''), 'Email wajib diisi');
      expect(validateEmail('   '), 'Email wajib diisi');
    });

    test('tanpa @ → format tidak valid', () {
      expect(validateEmail('budi.mail.com'), 'Format email tidak valid');
    });

    test('spasi di tengah → format tidak valid', () {
      expect(validateEmail('budi @mail.com'), 'Format email tidak valid');
    });

    test('spasi di awal dan akhir diabaikan (dibuang sebelum dikirim)', () {
      expect(validateEmail('  budi@mail.com '), isNull);
    });

    test('email tanpa titik di domain tetap diterima (akun dari curl)', () {
      expect(validateEmail('budi@localhost'), isNull);
    });
  });

  group('validateLoginPassword', () {
    test('kosong → wajib diisi', () {
      expect(validateLoginPassword(null), 'Password wajib diisi');
      expect(validateLoginPassword(''), 'Password wajib diisi');
    });

    test('tidak di-trim: password berisi spasi saja dianggap terisi', () {
      expect(validateLoginPassword('   '), isNull);
    });

    test('panjang tidak dicek saat masuk (sama seperti server)', () {
      expect(validateLoginPassword('a'), isNull);
    });
  });
}
