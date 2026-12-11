import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/utils/profile_validators.dart';

// Tugas P.1.4: validasi form Profil di HP (US-17). Aturannya tidak lebih
// ketat dari server (architecture.md 7.5.1, 7.5.3).
void main() {
  group('validateDisplayName (PR-2)', () {
    test('kosong atau spasi saja → valid (nama dihapus)', () {
      expect(validateDisplayName(''), isNull);
      expect(validateDisplayName('   '), isNull);
      expect(validateDisplayName(null), isNull);
    });

    test('50 karakter → valid; 51 → ditolak', () {
      expect(validateDisplayName('a' * 50), isNull);
      expect(validateDisplayName('a' * 51), 'Nama maksimal 50 karakter');
    });

    test('panjang dihitung setelah trim', () {
      expect(validateDisplayName('  ${'a' * 50}  '), isNull);
    });

    test('emoji dihitung per unit UTF-16, sama dengan @Size Java', () {
      // 25 emoji = 50 unit UTF-16.
      expect(validateDisplayName('😀' * 25), isNull);
      expect(validateDisplayName('😀' * 25 + 'a'), 'Nama maksimal 50 karakter');
    });

    test('baris baru atau karakter kontrol di tengah → ditolak', () {
      const message = 'Nama tidak boleh berisi baris baru';
      expect(validateDisplayName('Budi\nSantoso'), message);
      expect(validateDisplayName('Budi\tSantoso'), message);
      expect(validateDisplayName('Budi\u0085Santoso'), message);
    });

    test('baris baru di tepi dibuang trim → valid', () {
      expect(validateDisplayName('\nBudi\n'), isNull);
    });
  });

  group('normalizeDisplayName', () {
    test('di-trim; kosong → null', () {
      expect(normalizeDisplayName('  Budi  '), 'Budi');
      expect(normalizeDisplayName('   '), isNull);
      expect(normalizeDisplayName(''), isNull);
    });
  });

  group('validateCurrentPassword (PR-3)', () {
    test('kosong → wajib diisi', () {
      expect(validateCurrentPassword(''), 'Password saat ini wajib diisi');
      expect(validateCurrentPassword(null), 'Password saat ini wajib diisi');
    });

    test(
      'spasi saja → diterima di HP (server yang menolak), tidak di-trim',
      () {
        expect(validateCurrentPassword(' '), isNull);
        expect(validateCurrentPassword('rahasia'), isNull);
      },
    );
  });
}
