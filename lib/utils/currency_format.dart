import 'package:intl/intl.dart';

import '../config/app_constants.dart';

final _idrFormat = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp',
  decimalDigits: 0,
);

final _idrInputFormat = NumberFormat.decimalPattern('id_ID');

// Angka polos ("54990") atau titik ribuan tiap 3 digit ("54.990").
final _idrInput = RegExp(r'^(\d+|\d{1,3}(\.\d{3})+)$');

/// Format rupiah tanpa desimal, contoh `Rp54.990` (BR-12).
String formatIdr(int amountIdr) => _idrFormat.format(amountIdr);

/// Format isi kolom nominal, contoh `54.990` (tanpa `Rp`, karena "Rp" sudah
/// jadi prefix kolom). Hasilnya bisa dibaca lagi oleh [parseIdr].
String formatIdrInput(int amountIdr) => _idrInputFormat.format(amountIdr);

/// Membaca input nominal (BR-08): `"54990"` dan `"54.990"` menjadi `54990`.
///
/// Spasi di awal dan akhir diabaikan. Mengembalikan `null` bila formatnya
/// tidak valid: titik yang tidak tiap 3 digit, koma, desimal, tanda minus,
/// awalan `Rp`, atau angka yang terlalu besar untuk `int`. Batas nominal
/// tidak dicek di sini; pakai [validateIdr].
int? parseIdr(String input) {
  final digits = _digitsOf(input);
  return digits == null ? null : int.tryParse(digits);
}

/// Validator kolom nominal (BR-08) yang bisa langsung dipakai sebagai
/// `validator` di `TextFormField`. Mengembalikan `null` bila valid, atau
/// pesan kesalahan bila tidak.
String? validateIdr(String? input) {
  if (input == null || input.trim().isEmpty) return 'Biaya wajib diisi';
  final digits = _digitsOf(input);
  if (digits == null) return 'Masukkan angka bulat, contoh 54.990';
  final value = int.tryParse(digits);
  // Format sudah valid, jadi `null` di sini berarti angkanya melebihi `int`.
  if (value == null || value > maxPriceIdr) {
    return 'Maksimal ${formatIdr(maxPriceIdr)}';
  }
  if (value < minPriceIdr) return 'Minimal ${formatIdr(minPriceIdr)}';
  return null;
}

/// Digit dari [input] tanpa titik ribuan, atau `null` bila formatnya salah.
String? _digitsOf(String input) {
  final trimmed = input.trim();
  if (!_idrInput.hasMatch(trimmed)) return null;
  return trimmed.replaceAll('.', '');
}
