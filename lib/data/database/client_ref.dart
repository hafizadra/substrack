import 'dart:convert';
import 'dart:math';

/// Panjang `clientRef`: 16 byte acak dalam base64url tanpa `=`.
const clientRefLength = 22;

/// Penanda acak yang dibuat HP untuk setiap langganan (architecture.md
/// 7.4.2). Server memakainya untuk mengenali POST yang diulang, jadi harus
/// unik per akun: 128 bit acak dari [Random.secure] membuat tabrakan praktis
/// mustahil.
///
/// Hasilnya hanya berisi `A-Z a-z 0-9 _ -`, cocok dengan pola server
/// `^[A-Za-z0-9_-]{1,64}$`. [random] hanya diisi test.
String generateClientRef({Random? random}) {
  final source = random ?? Random.secure();
  final bytes = List<int>.generate(16, (_) => source.nextInt(256));
  return base64Url.encode(bytes).replaceAll('=', '');
}
