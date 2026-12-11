/// Sesi pengguna yang sedang masuk (US-01, tugas B.2.3).
///
/// Disimpan utuh sebagai satu item di Keychain/Keystore, supaya email dan
/// nama tampilan tetap tersedia saat server mati dan token tidak pernah
/// tersimpan tanpa pemiliknya.
class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.userId,
    required this.email,
    this.displayName,
  });

  /// JWT dari `POST /auth/login`, dikirim sebagai `Authorization: Bearer`.
  final String accessToken;

  /// `id` pengguna di server.
  final int userId;

  /// Email yang sudah dinormalisasi server (trim + huruf kecil).
  final String email;

  /// Nama tampilan dari server (US-17, tugas P.1.3); `null` = belum diisi.
  final String? displayName;

  /// [displayName] memakai fungsi supaya bisa dikosongkan:
  /// `copyWith(displayName: () => null)` menghapus nama, sedangkan tanpa
  /// parameter itu nama tidak berubah (pola yang sama dengan `Subscription`).
  AuthSession copyWith({
    String? accessToken,
    int? userId,
    String? email,
    String? Function()? displayName,
  }) {
    return AuthSession(
      accessToken: accessToken ?? this.accessToken,
      userId: userId ?? this.userId,
      email: email ?? this.email,
      displayName: displayName != null ? displayName() : this.displayName,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AuthSession &&
      other.accessToken == accessToken &&
      other.userId == userId &&
      other.email == email &&
      other.displayName == displayName;

  @override
  int get hashCode => Object.hash(accessToken, userId, email, displayName);

  /// Token sengaja tidak dicetak, supaya tidak bocor ke log. Nama juga
  /// tidak, supaya data pribadi di log tidak bertambah.
  @override
  String toString() => 'AuthSession(userId: $userId, email: $email)';
}
