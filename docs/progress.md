# Progres

Diperbarui oleh agent setiap kali tugas roadmap selesai. Entri terbaru di atas.

## Status sekarang

- Fase: 0 — Fondasi
- Tugas berikutnya: 0.4
- Blocker: —

## Log

<!-- Format:
### YYYY-MM-DD — Tugas X.Y: judul
- Yang dibuat/diubah:
- Keputusan penting dan alasannya:
- Catatan untuk sesi berikutnya:
-->

### 2026-11-16 — Tugas 0.3: tema Material 3, locale id_ID, app.dart
- Yang dibuat/diubah: `lib/ui/core/themes/app_theme.dart` (`AppTheme.light`/`dark` dari
  `ColorScheme.fromSeed`, seed indigo `#4F46E5`, tap target 48 dp); `lib/app.dart`
  (`SubscriptionTrackerApp` dipindah dari main, `ThemeMode.system`, locale + delegates id_ID);
  `lib/main.dart` hanya `main()` dengan `Intl.defaultLocale = 'id_ID'` dan
  `initializeDateFormatting('id_ID')`; `test/smoke_test.dart` ditambah test locale dan tema.
  `.gitkeep` di `lib/ui/core/themes/` dihapus.
- Keputusan penting dan alasannya: mode tema mengikuti sistem (disetujui); pilihan manual tidak
  ada di roadmap. `GlobalMaterialLocalizations.delegates` sudah mencakup Material, Widgets,
  dan Cupertino.
- Catatan untuk sesi berikutnya: `app.dart` masih `MaterialApp` dengan `home` placeholder;
  ganti ke `MaterialApp.router` di 0.4. Unit test Dart murni yang memakai `DateFormat`
  (1.6) perlu memanggil `initializeDateFormatting('id_ID')` sendiri di `setUpAll`.

### 2026-11-16 — Tugas 0.2: package tahap 1
- Yang dibuat/diubah: `pubspec.yaml`/`pubspec.lock` lewat `flutter pub add` — flutter_localizations
  (SDK), flutter_riverpod ^3.5.0, riverpod_annotation ^4.0.8, drift ^2.35.4, drift_flutter ^0.3.1,
  go_router ^18.1.4, shared_preferences ^2.5.6, intl ^0.20.3; dev: build_runner ^2.17.1,
  drift_dev ^2.35.3, riverpod_generator ^4.0.10. `lib/main.dart` dibungkus `ProviderScope`.
- Keputusan penting dan alasannya: flutter_localizations ditambahkan sebelum intl agar versi intl
  mengikuti kunci SDK (mencegah konflik di 0.3). flutter_local_notifications, timezone,
  flutter_timezone ditunda ke 6.1 (butuh konfigurasi native); fl_chart ke rilis 2.
- Catatan untuk sesi berikutnya: build_runner 2.17 mengabaikan opsi
  `--delete-conflicting-outputs` (sudah dihapus, hanya peringatan); perintah di AGENTS.md
  bisa disederhanakan menjadi `dart run build_runner build`. Belum ada file `*.g.dart`
  karena belum ada kode beranotasi.

### 2026-11-16 — Tugas 0.1: hapus kode counter, buat struktur folder
- Yang dibuat/diubah: `lib/main.dart` jadi placeholder minimal (`SubscriptionTrackerApp`);
  `test/widget_test.dart` (test counter) dihapus, diganti `test/smoke_test.dart`;
  folder sesuai architecture.md bagian 2 dibuat, masing-masing berisi `.gitkeep`.
- Keputusan penting dan alasannya: folder kosong dijaga dengan `.gitkeep` karena Git tidak
  menyimpan folder kosong; file `.dart` belum dibuat karena punya tugas roadmap sendiri.
- Catatan untuk sesi berikutnya: hapus `.gitkeep` saat folder sudah berisi file;
  `main.dart` akan diganti di 0.2 (ProviderScope) dan 0.3 (`app.dart`).

### 2026-11-16 — Dokumen project dibuat
- Dibuat: AGENTS.md, CLAUDE.md, docs/requirements.md, docs/architecture.md, docs/roadmap.md.
- Keputusan: tahap 1 offline dengan Drift; backend Spring Boot di tahap 2; US-14 turun ke Should;
  uang sebagai int rupiah; tanggal sebagai teks ISO.
- Pertanyaan terbuka: lihat requirements.md bagian 7.
