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

/// Email saat daftar (tugas B.2.6). Aturannya: **tidak lebih ketat dari
/// server** (`RegisterRequest.java`). Validasi format lengkap (`@Email`
/// Hibernate) hanya ada di server; aplikasi hanya mencegah kesalahan yang
/// jelas, dan pesan `errors.email` dari server tampil di bawah kolom.
///
/// Email diperiksa dalam bentuk yang dilihat server: di-trim oleh repository
/// (`trim` Dart), lalu di-trim lagi dan dikecilkan oleh server.
String? validateRegisterEmail(String? input) {
  final email = _javaTrim((input ?? '').trim()).toLowerCase();
  if (_isJavaBlank(email)) return 'Email wajib diisi';
  if (email.length > 254) return 'Email maksimal 254 karakter';
  // Spasi tidak dicek: server menerimanya di bagian lokal berkutip
  // (`"a b"@c.com`), jadi format selebihnya diserahkan ke server.
  if (!email.contains('@')) return 'Format email tidak valid';
  return null;
}

/// Password saat daftar (tugas B.2.6): sama persis dengan server
/// (`RegisterRequest.java:23-25`), dengan teks dan urutan pesan yang sama
/// (`GlobalExceptionHandler.java:45-46`: NotBlank → Size → MaxUtf8Bytes).
/// Password tidak di-trim.
String? validateRegisterPassword(String? input) {
  final password = input ?? '';
  if (_isJavaBlank(password)) return 'Password wajib diisi';
  // `String.length` Dart = unit UTF-16, sama dengan `@Size` di Java.
  if (password.length < 8 || password.length > 64) {
    return 'Password minimal 8 dan maksimal 64 karakter';
  }
  if (_javaUtf8Length(password) > 72) {
    return 'Password terlalu panjang. Kurangi huruf khusus atau emoji.';
  }
  return null;
}

/// `String.isBlank()` Java: kosong atau hanya berisi karakter
/// `Character.isWhitespace`. Berbeda dengan `trim()` Dart: spasi tak-putus
/// (U+00A0, U+2007, U+202F) **bukan** spasi bagi Java.
bool _isJavaBlank(String text) => text.codeUnits.every(_isJavaWhitespace);

bool _isJavaWhitespace(int c) =>
    (c >= 0x09 && c <= 0x0D) ||
    (c >= 0x1C && c <= 0x20) ||
    c == 0x1680 ||
    (c >= 0x2000 && c <= 0x2006) ||
    (c >= 0x2008 && c <= 0x200A) ||
    c == 0x2028 ||
    c == 0x2029 ||
    c == 0x205F ||
    c == 0x3000;

/// `String.trim()` Java: membuang karakter U+0000–U+0020 di awal dan akhir.
String _javaTrim(String text) {
  var start = 0;
  var end = text.length;
  while (start < end && text.codeUnitAt(start) <= 0x20) {
    start++;
  }
  while (end > start && text.codeUnitAt(end - 1) <= 0x20) {
    end--;
  }
  return text.substring(start, end);
}

/// Panjang `getBytes(UTF_8)` Java. Dihitung per code point (`runes`): emoji
/// = 4 byte. Surrogate tunggal yang rusak menjadi `?` (1 byte) di Java,
/// sedangkan `utf8.encode` Dart menjadikannya 3 byte, jadi tidak dipakai.
int _javaUtf8Length(String text) {
  var bytes = 0;
  for (final rune in text.runes) {
    bytes += switch (rune) {
      < 0x80 => 1,
      < 0x800 => 2,
      >= 0xD800 && <= 0xDFFF => 1,
      < 0x10000 => 3,
      _ => 4,
    };
  }
  return bytes;
}
