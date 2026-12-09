/// Validasi form akun (US-01). Mengembalikan `null` bila valid, sesuai
/// kontrak `validator` pada `TextFormField`.
library;

/// Email wajib diisi, dengan format longgar: setelah spasi di awal dan akhir
/// dibuang, harus ada `@` dan tidak ada spasi di tengah (tugas B.2.5).
///
/// Sengaja longgar: akun yang dibuat lewat `curl`/Swagger dengan email
/// tidak biasa tetap bisa masuk; server yang memutuskan email itu terdaftar
/// atau tidak.
String? validateEmail(String? input) {
  final email = input?.trim() ?? '';
  if (email.isEmpty) return 'Email wajib diisi';
  if (!email.contains('@') || email.contains(RegExp(r'\s'))) {
    return 'Format email tidak valid';
  }
  return null;
}

/// Password saat masuk: hanya wajib diisi, tanpa cek panjang (sama seperti
/// server). Password tidak pernah di-trim, jadi password berisi spasi saja
/// tetap dianggap terisi.
String? validateLoginPassword(String? input) {
  if (input == null || input.isEmpty) return 'Password wajib diisi';
  return null;
}
