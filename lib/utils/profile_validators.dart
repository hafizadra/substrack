/// Validasi form Profil (US-17, tugas P.1.4). Mengembalikan `null` bila
/// valid. Aturannya **tidak lebih ketat dari server** (`substrack-api`,
/// `UpdateDisplayNameRequest`, `ChangeEmailRequest`,
/// `ChangePasswordRequest`); pesan server per kolom tetap tampil di bawah
/// kolomnya.
///
/// Email baru memakai `validateRegisterEmail` dan password baru memakai
/// `validateRegisterPassword` dari `auth_validators.dart`, sama persis dengan
/// layar Daftar.
library;

/// Batas panjang nama tampilan, dalam unit UTF-16 (`@Size(max = 50)` Java).
const displayNameMaxLength = 50;

/// Nama yang dikirim ke server: di-trim; kosong setelah trim berarti nama
/// dihapus (`null`), aturan P2.
String? normalizeDisplayName(String input) {
  final name = input.trim();
  return name.isEmpty ? null : name;
}

/// Nama tampilan (PR-2): opsional, maksimal 50 karakter setelah di-trim, dan
/// tanpa karakter kontrol (`\p{Cc}`, termasuk baris baru) di tengah nama.
///
/// Pemisah baris/paragraf Unicode (U+2028, U+2029) hanya ditolak server
/// (keputusan P.1.2); pesannya tampil di bawah kolom yang sama.
String? validateDisplayName(String? input) {
  final name = (input ?? '').trim();
  if (name.length > displayNameMaxLength) return 'Nama maksimal 50 karakter';
  if (name.codeUnits.any(_isControl)) {
    return 'Nama tidak boleh berisi baris baru';
  }
  return null;
}

/// Password saat ini (PR-3): hanya wajib diisi. Server memakai `@NotBlank`
/// (password berisi spasi saja juga ditolak, dengan pesan yang sama); di
/// HP cukup kosong, supaya tidak lebih ketat dari server. Tidak di-trim.
String? validateCurrentPassword(String? input) {
  if (input == null || input.isEmpty) return 'Password saat ini wajib diisi';
  return null;
}

/// Kategori Unicode `Cc`: U+0000–U+001F dan U+007F–U+009F.
bool _isControl(int c) => c <= 0x1F || (c >= 0x7F && c <= 0x9F);
