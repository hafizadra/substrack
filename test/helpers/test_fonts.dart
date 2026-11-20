import 'dart:io';

import 'package:flutter/services.dart';

// Flutter test bawaan memakai font "Ahem": setiap huruf berupa kotak selebar
// ukuran hurufnya, kira-kira 1,8× lebih lebar dari font asli. Test ukuran
// huruf (tugas 7.1) memakai Roboto asli supaya overflow yang dilaporkan sama
// dengan di HP.
//
// Roboto diambil dari cache SDK Flutter (`bin/cache/artifacts/material_fonts`,
// artefak yang selalu diunduh `flutter`). Lokasi SDK dibaca dari variabel
// `FLUTTER_ROOT`, yang diisi oleh tool `flutter` sendiri saat `flutter test`,
// jadi tidak bergantung pada path di komputer tertentu.

/// Nama font yang dipakai tema: Roboto (Material) serta CupertinoSystemText
/// dan CupertinoSystemDisplay (teks di iPhone, aslinya SF Pro). Di test,
/// ketiganya diisi Roboto: lebarnya mendekati SF Pro, dan font Apple tidak
/// boleh disalin ke repo.
const _families = ['Roboto', 'CupertinoSystemText', 'CupertinoSystemDisplay'];

/// Berat yang dipakai teks aplikasi: normal (400), medium (500), tebal (700).
const _files = ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf'];

/// Memuat Roboto asli untuk semua test di file pemanggil. Panggil dari
/// `setUpAll`. Gagal dengan pesan jelas bila font tidak ditemukan, supaya
/// test tidak diam-diam kembali memakai Ahem.
Future<void> loadRealFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) {
    throw StateError(
      'FLUTTER_ROOT tidak ada. Jalankan test lewat `flutter test`.',
    );
  }
  final dir = '$root/bin/cache/artifacts/material_fonts';
  final fonts = [
    for (final name in _files) File('$dir/$name').readAsBytesSync(),
  ];
  for (final family in _families) {
    final loader = FontLoader(family);
    for (final bytes in fonts) {
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}
