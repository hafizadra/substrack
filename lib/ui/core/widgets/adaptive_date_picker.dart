import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../domain/date_only.dart';

/// Membuka pemilih tanggal sesuai platform: roda `CupertinoDatePicker` di
/// iPhone, kalender `showDatePicker` Material di Android.
///
/// Semua tanggal masuk dan keluar berbentuk tanggal tanpa jam (lihat
/// [dateOnly]). Mengembalikan `null` bila pengguna membatalkan.
/// [initialDate] harus berada di antara [firstDate] dan [lastDate].
Future<DateTime?> showAdaptiveDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) async {
  // Picker Flutter bekerja dengan waktu lokal; tanggal UTC diubah ke tanggal
  // lokal yang sama, lalu hasilnya dikembalikan ke bentuk dateOnly.
  final initial = _local(initialDate);
  final first = _local(firstDate);
  final last = _local(lastDate);

  // Platform dibaca dari Theme (bukan dart:io) supaya test bisa memaksa
  // tampilan iOS lewat `ThemeData(platform: TargetPlatform.iOS)`.
  final picker = switch (Theme.of(context).platform) {
    TargetPlatform.iOS ||
    TargetPlatform.macOS => _showCupertino(context, initial, first, last),
    _ => showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    ),
  };
  final picked = await picker;
  return picked == null ? null : dateOnly(picked);
}

DateTime _local(DateTime date) => DateTime(date.year, date.month, date.day);

Future<DateTime?> _showCupertino(
  BuildContext context,
  DateTime initial,
  DateTime first,
  DateTime last,
) {
  // Roda mengubah nilai ini setiap kali digulir; baru dikembalikan saat
  // "Selesai" diketuk.
  var selected = initial;
  return showCupertinoModalPopup<DateTime>(
    context: context,
    builder: (context) => Container(
      height: 300,
      color: CupertinoColors.systemBackground.resolveFrom(context),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CupertinoButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Batal'),
                ),
                CupertinoButton(
                  onPressed: () => Navigator.of(context).pop(selected),
                  child: const Text('Selesai'),
                ),
              ],
            ),
            Expanded(
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.date,
                dateOrder: DatePickerDateOrder.dmy,
                initialDateTime: initial,
                minimumDate: first,
                maximumDate: last,
                onDateTimeChanged: (value) => selected = value,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
