# AGENTS.md — Subscription Tracker (Flutter)

Instruksi untuk AI coding agent. Baca file ini di awal setiap sesi.

## Tentang project

Aplikasi mobile (Android dan iOS) untuk mencatat langganan berbayar dan free trial,
mengirim pengingat sebelum tagihan, dan menghitung total pengeluaran.
Tugas perorangan mata kuliah Mobile App Development, Informatika Universitas Ciputra.

- Nama aplikasi yang tampil ke pengguna adalah **"SubsTrack"**. Semua teks antarmuka,
  notifikasi, dan petunjuk memakai nama itu. "Subscription Tracker" hanya nama project kuliah
  (judul dokumen), bukan nama aplikasi.

- Kebutuhan dan aturan bisnis: `docs/requirements.md` (sumber kebenaran perilaku aplikasi)
- Arsitektur, skema data, package: `docs/architecture.md`
- Urutan tugas: `docs/roadmap.md`
- Status terakhir dan keputusan: `docs/progress.md`
- Dokumen asal (hanya rujukan, jangan diubah): `docs/source/`. Folder ini diabaikan git dan
  hanya ada di komputer lokal karena memuat data pribadi orang lain; jangan pernah meng-commit-nya.

## Tahap saat ini

Tahap 1: aplikasi berjalan **offline penuh** dengan Drift. Belum ada backend, login,
Dio, atau flutter_secure_storage. Jangan menambahkannya sebelum roadmap sampai ke tahap 2.

## Teknologi (sudah final)

- Flutter stable, Dart 3, Material 3, teks UI bahasa Indonesia, locale `id_ID`
- State: Riverpod dengan code generation (`riverpod_annotation`); ViewModel = `AsyncNotifier`
  atau `StreamNotifier` (StreamNotifier untuk data yang terus berubah dari `watchAll`);
  `Notifier` biasa untuk layar yang tidak memuat data saat dibuka (misalnya form Masuk),
  dengan proses kirim dicatat sebagai field di state (`isSubmitting`)
- Database lokal: Drift (SQLite)
- Navigasi: go_router · Grafik: fl_chart
- Notifikasi: flutter_local_notifications + timezone + flutter_timezone
- Pengaturan ringan: shared_preferences
- **Jangan menambah, mengganti, atau meng-upgrade package tanpa persetujuan saya.**

## Aturan arsitektur

- `lib/ui/<fitur>/widgets/` = view, `lib/ui/<fitur>/view_models/` = ViewModel.
- View hanya membaca ViewModel. View tidak boleh memanggil repository, database, atau service.
- ViewModel hanya bicara ke repository (lewat provider), tidak pernah ke Drift langsung.
- Repository adalah satu-satunya pintu data. Selalu ada interface abstrak
  (`SubscriptionRepository`) dan implementasi (`LocalSubscriptionRepository`), supaya
  tahap 2 cukup menambah implementasi baru tanpa mengubah ViewModel dan UI.
- Logika bisnis murni (biaya, tanggal tagihan, pengingat, trial) ada di `lib/domain/logic/`
  sebagai Dart murni tanpa import Flutter, dan wajib punya unit test.
- Model domain di `lib/domain/models/` immutable, dengan `copyWith`.
- UI memakai Material 3. Untuk switch, dialog konfirmasi, indikator loading, date picker, dan
  segmented control, gunakan versi adaptif (misalnya `Switch.adaptive`, `AlertDialog.adaptive`,
  `CircularProgressIndicator.adaptive`, `AdaptiveSegmentedControl`) agar tampil bergaya iOS di
  iPhone dan Material di Android.
  Selain komponen itu, jangan membuat UI terpisah per platform.

## Aturan data yang tidak boleh dilanggar

- Nominal uang = `int` rupiah. Jangan pernah memakai `double` untuk uang.
- Tanggal tagihan disimpan sebagai tanggal tanpa jam (`YYYY-MM-DD`), bukan DateTime UTC.
- Status langganan memakai enum: TRIAL, ACTIVE, PAUSED, CANCELLED, EXPIRED.
- Aturan bisnis bernomor BR-xx di `docs/requirements.md`. Saat mengimplementasikan,
  sebut nomor BR-nya di komentar test.

## Aturan test

- Test yang butuh provider wajib memakai `createTestContainer()` (test ViewModel/provider)
  atau `testProviderScope()` (test widget) dari `test/helpers/test_providers.dart`.
  Jangan membuat `ProviderContainer` atau `ProviderScope` sendiri.
- shared_preferences di test hanya diatur lewat helper: parameter `sharedPreferences`
  pada kedua fungsi di atas, atau `setTestSharedPreferences()` untuk test tanpa container.
  Jangan memanggil `SharedPreferences.setMockInitialValues` langsung.

## Gaya kode

- Lolos `flutter analyze` tanpa error dan warning; format dengan `dart format .`.
- Nama file snake_case, kelas PascalCase, konstanta lowerCamelCase.
- Pakai `const` constructor bila memungkinkan; pecah widget lebih dari ~150 baris.
- File hasil generate (`*.g.dart`) jangan diedit manual.

## Perintah

- Generate kode: `dart run build_runner build`
- Cek: `flutter analyze` lalu `flutter test`
- Format: `dart format .`
- Jalankan: `flutter run`

## Aturan kerja

1. Untuk tugas yang menyentuh lebih dari satu file: jelaskan rencana (file yang dibuat/diubah)
   dan tunggu persetujuan saya sebelum menulis kode.
2. Kerjakan satu tugas roadmap per sesi. Ubah hanya file yang relevan dengan tugas itu.
   Jangan refactor, rename, atau memformat ulang file lain.
3. Jangan mengubah `android/`, `ios/`, atau `pubspec.yaml` tanpa menyebutkannya di rencana.
4. Jangan menghapus atau melemahkan test agar lulus. Kalau test lama gagal, laporkan dan jelaskan.
5. Perbaiki penyebab error, bukan gejalanya. Jangan membungkam error dengan `!`
   atau `try-catch` umum.
6. Setelah selesai: jalankan build_runner (bila perlu), `flutter analyze`, dan `flutter test`,
   lalu ringkas file yang diubah, alasannya, dan cara saya mengujinya secara manual.
7. Centang tugas di `docs/roadmap.md` dan tambahkan catatan singkat di `docs/progress.md`.
8. Saya sedang belajar Flutter: jelaskan konsep Dart/Flutter baru yang kamu pakai
   dengan bahasa sederhana.
9. Kalau `docs/requirements.md` ambigu atau bertentangan dengan permintaan saya, tanyakan dulu.
