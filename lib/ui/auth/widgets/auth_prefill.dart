/// Isian awal saat berpindah antara layar Masuk dan Daftar (tugas B.2.6).
///
/// Dikirim lewat `extra` go_router, bukan query `?email=`, supaya email tidak
/// tercatat di alamat atau log router. Password tidak pernah dibawa.
class AuthPrefill {
  const AuthPrefill({required this.email, this.notice});

  /// Teks kolom email apa adanya.
  final String email;

  /// Pemberitahuan di layar Masuk, misalnya setelah akun dibuat tetapi login
  /// otomatis gagal. Layar Daftar mengabaikannya.
  final String? notice;
}
