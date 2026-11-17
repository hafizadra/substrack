// Tanggal tanpa jam di domain diwakili `DateTime.utc(y, m, d)` (jam 00:00 UTC),
// sehingga perhitungan hari tidak bergeser karena DST atau zona waktu.

/// Mengambil tahun, bulan, dan hari dari [value] sebagaimana tertulis di
/// [value] (lokal tetap lokal, UTC tetap UTC), lalu membuang komponen jamnya.
DateTime dateOnly(DateTime value) =>
    DateTime.utc(value.year, value.month, value.day);

/// `true` bila [value] sudah berbentuk tanggal tanpa jam: UTC dan 00:00:00.000000.
bool isDateOnly(DateTime value) =>
    value.isUtc &&
    value.hour == 0 &&
    value.minute == 0 &&
    value.second == 0 &&
    value.millisecond == 0 &&
    value.microsecond == 0;
