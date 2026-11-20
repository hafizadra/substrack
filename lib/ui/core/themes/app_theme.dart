import 'package:flutter/material.dart';

/// Tema Material 3 aplikasi, versi terang dan gelap (NFR-04).
abstract final class AppTheme {
  /// Warna merek, sama dengan latar ikon dan splash (tugas 7.2). Varian
  /// `tonalSpot` bawaan meredupkannya untuk warna antarmuka (tugas 7.1).
  static const Color seedColor = Color(0xFF5C34E5);

  static ThemeData get light => _build(Brightness.light);

  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seedColor,
        brightness: brightness,
      ),
      // Area sentuh minimal 48 dp (NFR-04).
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }
}
