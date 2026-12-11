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
  /// dengan email dan nama tampilan terbaru. Sesi yang tersimpan diperbarui
  /// hanya bila masih memakai token yang sama.
  Future<AuthSession> fetchProfile(AuthSession session);

  /// Mengubah nama tampilan (`PATCH /auth/me`, US-17, tugas P.1.3); `null`
  /// menghapusnya.
  ///
  /// Ketiga method profil mengembalikan sesi baru yang sudah disimpan di HP.
  /// Sesi hanya disimpan bila sesi tersimpan saat jawaban tiba masih milik
  /// pengguna yang sama, supaya Keluar selama request tidak dibatalkan.
  Future<AuthSession> updateDisplayName(String? displayName);

  /// Mengganti email (`PUT /auth/me/email`); token tetap berlaku.
  Future<AuthSession> changeEmail({
    required String email,
    required String currentPassword,
  });

  /// Mengganti password (`PUT /auth/me/password`). Server mencabut semua
  /// token lama dan mengembalikan token baru, yang disimpan di sini.
  Future<AuthSession> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  /// Keluar: menghapus sesi di HP, tanpa request ke server.
  Future<void> logout();
}
