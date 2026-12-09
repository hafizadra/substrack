import '../../domain/models/auth_session.dart';

/// Tempat menyimpan sesi masuk di HP (tugas B.2.3).
///
/// Implementasi aplikasi: `SecureTokenStorage` (Keychain/Keystore). Test
/// memakai `FakeTokenStorage` lewat helper test.
abstract interface class TokenStorage {
  /// Sesi tersimpan; `null` bila belum masuk, sudah keluar, atau aplikasi
  /// baru saja dipasang ulang.
  Future<AuthSession?> read();

  /// Menyimpan [session], menggantikan sesi sebelumnya.
  Future<void> write(AuthSession session);

  /// Menghapus sesi (keluar).
  Future<void> clear();
}
