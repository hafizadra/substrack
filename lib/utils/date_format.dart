import 'package:intl/intl.dart';

import '../domain/date_only.dart';

// Dibuat saat pertama dipakai, jadi `initializeDateFormatting('id_ID')`
// harus sudah dipanggil (main.dart, atau `setUpAll` di test).
final _dateFormat = DateFormat('d MMM y', 'id_ID');

/// Format tanggal Indonesia, contoh `12 Des 2026` (BR-12).
///
/// Tahun, bulan, dan hari dibaca sebagaimana tertulis di [date], tanpa
/// konversi zona waktu.
String formatDate(DateTime date) => _dateFormat.format(date);

/// Jumlah hari dari [today] ke [date]: positif bila [date] di masa depan,
/// `0` bila hari ini, negatif bila sudah lewat.
///
/// Keduanya harus tanggal tanpa jam (lihat [dateOnly]); selain itu melempar
/// [ArgumentError].
int daysUntil(DateTime date, {required DateTime today}) {
  _checkDateOnly(date, 'date');
  _checkDateOnly(today, 'today');
  // Keduanya 00:00 UTC, jadi selisihnya selalu kelipatan 24 jam.
  return date.difference(today).inDays;
}

/// Label sisa hari (BR-12): "Hari ini", "Besok", "X hari lagi". Tanggal yang
/// sudah lewat menjadi "Kemarin" atau "Lewat X hari".
String formatRemainingDays(DateTime date, {required DateTime today}) {
  final days = daysUntil(date, today: today);
  return switch (days) {
    0 => 'Hari ini',
    1 => 'Besok',
    -1 => 'Kemarin',
    > 1 => '$days hari lagi',
    _ => 'Lewat ${-days} hari',
  };
}

void _checkDateOnly(DateTime value, String name) {
  if (!isDateOnly(value)) {
    throw ArgumentError.value(value, name, 'harus tanggal tanpa jam (UTC)');
  }
}
