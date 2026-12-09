import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';

// Tugas B.2.2: teks AuthFailure milik aplikasi (US-01, architecture.md 7.3).
void main() {
  group('message', () {
    final cases = <AuthFailure, String>{
      const EmailTaken(): 'Email sudah digunakan',
      const InvalidCredentials(): 'Email atau password salah',
      ValidationFailed(): 'Periksa kembali isian yang ditandai.',
      const SessionExpired():
          'Sesi tidak valid atau sudah berakhir. Silakan masuk kembali.',
      const ServerUnreachable():
          'Server tidak dapat dihubungi. Periksa koneksi lalu coba lagi.',
      const ServerFailure(): 'Terjadi kesalahan di server. Coba lagi nanti.',
      const UnexpectedFailure(): 'Terjadi kesalahan tak terduga. Coba lagi.',
    };
    for (final MapEntry(key: failure, value: text) in cases.entries) {
      test('${failure.runtimeType}', () {
        expect(failure.message, text);
      });
    }

    test('debugInfo tidak ikut ditampilkan', () {
      expect(
        const UnexpectedFailure('HTTP 418, code: TEAPOT').message,
        'Terjadi kesalahan tak terduga. Coba lagi.',
      );
    });

    test('pesan per kolom dari server tidak mengubah pesan umum', () {
      final failure = ValidationFailed({'email': 'Format email tidak valid'});
      expect(failure.message, 'Periksa kembali isian yang ditandai.');
      expect(failure.fieldErrors['email'], 'Format email tidak valid');
    });
  });

  group('ValidationFailed', () {
    test('fieldErrors tidak bisa diubah, termasuk lewat map asalnya', () {
      final source = {'email': 'Email wajib diisi'};
      final failure = ValidationFailed(source);
      source['email'] = 'diubah';

      expect(failure.fieldErrors['email'], 'Email wajib diisi');
      expect(
        () => failure.fieldErrors['password'] = 'x',
        throwsUnsupportedError,
      );
    });

    test('sama bila isi kolomnya sama, urutan tidak berpengaruh', () {
      final a = ValidationFailed({'email': 'A', 'password': 'B'});
      final b = ValidationFailed({'password': 'B', 'email': 'A'});
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(ValidationFailed({'email': 'A'})));
    });
  });

  test('varian tanpa data sama dengan dirinya, beda dengan varian lain', () {
    expect(const EmailTaken(), const EmailTaken());
    expect(const SessionExpired(), isNot(const InvalidCredentials()));
    expect(const ServerFailure(), isNot(const ServerUnreachable()));
    expect(const UnexpectedFailure('a'), isNot(const UnexpectedFailure('b')));
  });
}
