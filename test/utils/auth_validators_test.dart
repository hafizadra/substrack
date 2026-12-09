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

  // US-01, tugas B.2.6. Email: aplikasi tidak boleh lebih ketat dari server
  // (RegisterRequest.java:18-20); format lengkap diperiksa server.
  group('validateRegisterEmail', () {
    test('kosong, hanya spasi, atau hanya karakter kontrol → wajib diisi', () {
      expect(validateRegisterEmail(null), 'Email wajib diisi');
      expect(validateRegisterEmail(''), 'Email wajib diisi');
      expect(validateRegisterEmail(' \t\n'), 'Email wajib diisi');
      // U+001F tidak dibuang trim Dart, tetapi dibuang trim Java.
      expect(validateRegisterEmail('\u001F'), 'Email wajib diisi');
    });

    test('lebih dari 254 karakter → pesan panjang dari server', () {
      final local = 'a' * 60;
      final email254 = '$local@${'b' * 189}.com';
      expect(email254.length, 254);
      expect(validateRegisterEmail(email254), isNull);
      expect(
        validateRegisterEmail('a$email254'),
        'Email maksimal 254 karakter',
      );
    });

    test('panjang dihitung setelah trim, seperti di server', () {
      final email254 = '${'a' * 60}@${'b' * 189}.com';
      expect(validateRegisterEmail('   $email254   '), isNull);
    });

    test('tanpa @ → format tidak valid', () {
      expect(
        validateRegisterEmail('budi.mail.com'),
        'Format email tidak valid',
      );
    });

    test('spasi di tengah tidak dicek di HP: diserahkan ke server', () {
      // Server menolak ini (spasi di luar tanda kutip) lewat errors.email.
      expect(validateRegisterEmail('budi @mail.com'), isNull);
    });

    // Diperiksa dengan validator @Email Hibernate 9.1.6 milik server: valid.
    for (final email in [
      'a@b',
      '"a b"@c.com',
      'é@c.com',
      'a@münchen.de',
      'a_b@c.com',
    ]) {
      test('"$email" sah di server → tidak ditolak aplikasi', () {
        expect(validateRegisterEmail(email), isNull);
      });
    }

    test('kasus yang ditolak server tetapi lolos di HP diserahkan ke server '
        '(pesannya tampil di bawah kolom, lihat register_screen_test)', () {
      expect(validateRegisterEmail('a@b.'), isNull);
    });
  });

  // US-01, tugas B.2.6. Password: sama persis dengan server
  // (RegisterRequest.java:23-25), urutan NotBlank → Size → MaxUtf8Bytes.
  group('validateRegisterPassword', () {
    test('kosong atau hanya spasi → wajib diisi (NotBlank Java)', () {
      expect(validateRegisterPassword(null), 'Password wajib diisi');
      expect(validateRegisterPassword(''), 'Password wajib diisi');
      expect(validateRegisterPassword(' ' * 8), 'Password wajib diisi');
      expect(validateRegisterPassword('　' * 8), 'Password wajib diisi');
    });

    test('spasi tak-putus bukan spasi bagi Java → dianggap terisi', () {
      expect(validateRegisterPassword(' ' * 8), isNull);
    });

    test('7 karakter ditolak, 8 dan 64 diterima, 65 ditolak', () {
      const message = 'Password minimal 8 dan maksimal 64 karakter';
      expect(validateRegisterPassword('a' * 7), message);
      expect(validateRegisterPassword('a' * 8), isNull);
      expect(validateRegisterPassword('a' * 64), isNull);
      expect(validateRegisterPassword('a' * 65), message);
    });

    test('tidak di-trim: spasi di awal dan akhir ikut dihitung', () {
      expect(validateRegisterPassword(' rahasia '), isNull);
    });

    test('panjang dihitung dalam unit UTF-16: emoji = 2', () {
      // 4 emoji = 8 unit, 16 byte.
      expect(validateRegisterPassword('😀' * 4), isNull);
    });

    test('lebih dari 72 byte UTF-8 → pesan batas byte', () {
      const message =
          'Password terlalu panjang. Kurangi huruf khusus atau emoji.';
      // 18 emoji = 36 unit, 72 byte: masih boleh.
      expect(validateRegisterPassword('😀' * 18), isNull);
      // 19 emoji = 38 unit, 76 byte.
      expect(validateRegisterPassword('😀' * 19), message);
      // é = 2 byte: 37 karakter = 74 byte.
      expect(validateRegisterPassword('é' * 37), message);
    });

    test('lebih dari 64 karakter dan 72 byte → pesan panjang lebih dulu', () {
      expect(
        validateRegisterPassword('é' * 65),
        'Password minimal 8 dan maksimal 64 karakter',
      );
    });

    test('surrogate tunggal dihitung 1 byte, sama seperti Java', () {
      // 64 unit: 8 huruf + 56 surrogate tunggal = 64 byte versi Java
      // (utf8.encode Dart akan menghitung 176 byte).
      expect(validateRegisterPassword('a' * 8 + '\uD800' * 56), isNull);
    });
  });
}
