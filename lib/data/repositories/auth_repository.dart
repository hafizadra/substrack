import '../../domain/models/auth_session.dart';

/// Pintu data akun untuk ViewModel (US-01, tugas B.2.4).
///
/// Kegagalan dilempar sebagai `AuthFailure` (lihat `auth_failure.dart`),
/// kecuali [restoreSession] yang tidak pernah melempar.
abstract interface class AuthRepository {
  /// Mendaftarkan akun baru. Tidak membuat sesi: server tidak mengembalikan
  /// token, jadi pemanggil melanjutkan dengan [login].
  Future<void> register({required String email, required String password});

  /// Masuk, menyimpan sesi di HP, lalu mengembalikannya.
  Future<AuthSession> login({required String email, required String password});

  /// Sesi yang tersimpan di HP, tanpa request ke server. `null` bila belum
  /// masuk atau penyimpanan tidak bisa dibaca saat ini.
  Future<AuthSession?> restoreSession();

  /// Memeriksa [session] ke server (`GET /auth/me`) dan mengembalikan sesi
  /// dengan email terbaru. Sesi yang tersimpan diperbarui hanya bila masih
  /// memakai token yang sama.
  Future<AuthSession> fetchProfile(AuthSession session);

  /// Keluar: menghapus sesi di HP, tanpa request ke server.
  Future<void> logout();
}
