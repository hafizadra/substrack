/// Sesi pengguna yang sedang masuk (US-01, tugas B.2.3).
///
/// Disimpan utuh sebagai satu item di Keychain/Keystore, supaya email tetap
/// tersedia saat server mati dan token tidak pernah tersimpan tanpa
/// pemiliknya.
class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.userId,
    required this.email,
  });

  /// JWT dari `POST /auth/login`, dikirim sebagai `Authorization: Bearer`.
  final String accessToken;

  /// `id` pengguna di server.
  final int userId;

  /// Email yang sudah dinormalisasi server (trim + huruf kecil).
  final String email;

  AuthSession copyWith({String? accessToken, int? userId, String? email}) {
    return AuthSession(
      accessToken: accessToken ?? this.accessToken,
      userId: userId ?? this.userId,
      email: email ?? this.email,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AuthSession &&
      other.accessToken == accessToken &&
      other.userId == userId &&
      other.email == email;

  @override
  int get hashCode => Object.hash(accessToken, userId, email);

  /// Token sengaja tidak dicetak, supaya tidak bocor ke log.
  @override
  String toString() => 'AuthSession(userId: $userId, email: $email)';
}
