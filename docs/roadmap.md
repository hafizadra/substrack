# Roadmap — Subscription Tracker (Mobile)

Satu tugas = satu sesi agent = satu commit (atau beberapa commit kecil di satu branch).
Setiap tugas selesai bila: rencana disetujui, `flutter analyze` bersih, `flutter test` lulus,
aplikasi berjalan, dan perubahan sudah di-commit.

## Fase 0 — Fondasi

- [x] 0.1 Hapus kode counter bawaan; buat struktur folder sesuai `docs/architecture.md`
- [x] 0.2 Tambahkan package tahap 1 (lihat architecture.md bagian 5), jalankan build_runner
- [x] 0.3 Tema Material 3 (terang + gelap), locale `id_ID`, `app.dart`
- [x] 0.4 go_router dengan 3 tab kosong: Dashboard, Langganan, Pengaturan

## Fase 1 — Logika domain (Dart murni + unit test)

- [x] 1.1 Enum `BillingPeriod`, `SubscriptionStatus`; model `Subscription`, `Category` (immutable, copyWith)
- [x] 1.2 `CostCalculator` + test — BR-01, BR-02 (termasuk contoh TC-08 dan mingguan)
- [x] 1.3 `BillingDateCalculator` + test — BR-03 (31 Jan → 28 Feb → 31 Mar; kabisat; mingguan; tahunan 29 Feb)
- [x] 1.4 `ReminderPlanner` + test — BR-04, BR-05, BR-11 (batas hari per siklus, waktu sudah lewat, urutan terdekat)
- [x] 1.5 `TrialResolver` + test — BR-06 (konversi, pembatalan, validasi tanggal)
- [x] 1.6 `currency_format` dan `date_format` + test — BR-08, BR-12

## Fase 2 — Data

- [x] 2.1 Tabel Drift `categories`, `catalog_services`, `subscriptions` + seed kategori dan 20–30 layanan populer
- [x] 2.2 Interface `SubscriptionRepository` + `LocalSubscriptionRepository` (Stream daftar, get by id, add, update, delete) + test Drift in-memory
- [x] 2.3 `CategoryRepository` + provider-provider Riverpod untuk database dan repository

## Fase 3 — Layar langganan (US-02, US-05)

- [x] 3.1 Daftar langganan dengan data dari repository; empty state; kartu langganan (nama, harga, siklus, sisa hari)
- [x] 3.2 Form tambah: validasi BR-08, pilih siklus, tanggal, kategori, pengingat (US-02),
  termasuk helper date picker adaptif di `lib/ui/core/widgets/` (dipakai ulang di 5.1)
- [x] 3.2b Perbaikan form tambah: titik ribuan otomatis di kolom biaya; label dan teks bantuan
  kolom tanggal tagihan
- [x] 3.3a Detail + hapus dengan dialog konfirmasi adaptif; rute `/subscriptions/:id`; kartu bisa
  diketuk; form/detail tanpa NavigationBar; tampilan "tidak ditemukan" (US-05 AC2, AC3)
- [x] 3.3b Form ubah: `SubscriptionFormViewModel` family `id`, rute `/subscriptions/:id/edit`,
  tombol Ubah di detail (disembunyikan untuk TRIAL), simpan lewat `update` (US-05 AC1)
- [x] 3.3c Tanggal tagihan konsisten dengan siklus (BR-13): `nextPaymentDateRange` di
  `BillingDateCalculator` (dipakai ulang di 5.1), batas akhir date picker per siklus, tanggal
  dikosongkan dengan pesan bila siklus diganti, teks bantuan "Paling lambat …"
- [x] 3.4 Widget test form: field kosong ditandai, nominal tidak valid ditolak — sudah tercakup
  oleh test dari 3.2/3.2b di `test/ui/subscriptions/subscription_form_screen_test.dart`
  ("field kosong ditandai saat Simpan", "biaya tidak valid ditolak", "biaya sangat panjang
  ditolak dengan pesan maksimal"), didukung `subscription_form_view_model_test.dart` ("input
  tidak valid ditolak dan tidak disimpan") dan `test/utils/currency_format_test.dart`

## Fase 4 — Dashboard (US-07)

- [x] 4.1 `DashboardViewModel` memakai `CostCalculator`; total bulanan dan tahunan; update otomatis lewat Stream
- [x] 4.2 Ringkasan: jumlah langganan aktif, trial yang akan berakhir terdekat

## Fase 5 — Free trial (US-12)

- [x] 5.1 Toggle "Free trial" di form: tanggal mulai/berakhir, harga setelah trial, validasi;
  aktifkan kembali tombol Ubah di detail untuk TRIAL (disembunyikan sejak 3.3b), dan hapus
  pesan "Langganan trial belum bisa diubah" di form ubah (`isTrialLocked`, untuk deep link)
- [x] 5.2 Label "X hari lagi" di daftar dan detail; tombol "Saya sudah membatalkan trial ini"
- [x] 5.2b Pilihan "Aktif | Tidak aktif" di layar Langganan (segmented control adaptif),
  dengan tanggal perubahan status untuk langganan tidak aktif — mencicil US-06 AC2
- [x] 5.2c Langganan tidak aktif hanya bisa dilihat dan dihapus: tombol Ubah disembunyikan,
  pengaman di form ubah untuk alamat langsung
- [x] 5.3 Konversi trial saat aplikasi dibuka (BR-06), sekaligus roll-forward ACTIVE (BR-03)
  dan pemicu ulang saat aplikasi kembali dari latar belakang di hari berbeda

## Fase 6 — Pengingat (US-04)

- [x] 6.1 `NotificationService`: inisialisasi, timezone lokal, izin Android 13+/iOS, exact/inexact (BR-07)
- [x] 6.2 Jadwalkan/batalkan saat simpan, ubah, hapus, ganti status (BR-05, BR-10)
  - [x] 6.2a `SchedulingSubscriptionRepository` + teks notifikasi; gagal menjadwalkan tidak
    menggagalkan simpan
  - [x] 6.2b `requestPermissionOnce()` (penanda shared_preferences, BR-07), dipanggil form
    ViewModel sebelum menyimpan langganan dengan pengingat
- [x] 6.3 Saat aplikasi dibuka: jadwal ulang semua pengingat (BR-11). Konversi trial dan
  roll-forward sudah ada sejak 5.3; tambahkan langkah ini ke `SubscriptionMaintenanceService`
- [x] 6.4 Banner izin ditolak di dashboard; pengaturan jarak pengingat bawaan
  - [x] 6.4a Banner izin ditolak di dashboard (US-04 AC5); izin diperiksa ulang saat resume,
    jadwal ulang bila izin baru diizinkan
  - [x] 6.4b Pengaturan jarak pengingat bawaan di tab Pengaturan (shared_preferences)
  - Ditunda, opsional: tombol "Aktifkan pengingat tepat waktu" di Pengaturan (Android 14+),
    memanggil `requestExactAlarmsPermission()` yang membuka halaman sistem "Alarm & pengingat".
    Tanpa itu pengingat memakai jadwal tidak tepat (keputusan 6.1). Tidak relevan di iOS.
- [x] 6.5 Uji manual di perangkat/emulator Android dan simulator iOS (notifikasi uji dengan waktu dekat)
- [x] 6.6 Tindak lanjut temuan uji 6.5 (lihat `docs/manual_test_reminders.md` bagian 4)
  - [x] (a) Selidiki 6.4a-3 iOS ("Buka pengaturan" kadang membuka halaman utama Settings):
    URL yang dipakai plugin di iOS, versi iOS Simulator, dan perilaku iOS yang terdokumentasi.
    Belum diverifikasi di iPhone sungguhan; dicek saat uji perangkat asli di fase 7 (7.4)
  - [x] (b) Tambah petunjuk umum di banner dan snackbar (tanpa nama menu per platform), apa
    pun hasil (a)

## Fase 7 — Penyelesaian MVP

- [x] 7.1 Loading/error/empty state di semua layar; mode gelap; ukuran sentuh 48 dp
- [x] 7.2 Ikon aplikasi, nama aplikasi, splash (termasuk temuan 6.5: nama aplikasi yang tampil
  di Android masih "subscription_tracker", ikon masih logo Flutter bawaan)
- [x] 7.3 Uji ulang semua acceptance criteria US-02, 04, 05, 07, 12; perbarui `docs/progress.md`
- [x] 7.5 Refinement hasil usability testing (brief: `docs/usability_refinement_brief.md`)
  - [x] R1 Sakelar Free trial di baris paling atas form, keterangan baru, latar tonal
  - [x] R2 Chip pilihan cepat tanggal (tagihan dan trial berakhir) memakai validasi yang ada
  - [x] R3 Teks keterangan kartu total Dashboard diperbesar
  - [x] R4 (7.5b) Petunjuk satu kali "Mulai dari sini: catat langganan pertamamu." di Dashboard
    kosong; penanda `has_saved_subscription` di shared_preferences, teks EmptyView dikembalikan
- [x] 7.4 Uji di perangkat asli (ditutup 10 Des 2026)
  - [x] (a) Persiapan iPhone: signing dengan Apple ID gratis (Personal Team), Developer Mode,
    percayai profil developer. Perubahan `ios/` dari signing tidak di-commit
  - [x] (b) Cek ulang 6.4a-3 di iPhone sungguhan (langkah di `docs/manual_test_reminders.md`
    bagian 4)
  - [x] (c) Pengingat pukul 09.00 tampil sungguhan, tanpa notifikasi uji
  - [x] (d) Setelah instal ulang, bandingkan sakelar izin di Settings dengan status sebenarnya
    (notifikasi uji dan daftar terjadwal); patokannya notifikasi uji dan daftar terjadwal,
    bukan sakelar (lihat `docs/manual_test_reminders.md` bagian 4)
  - [ ] (e) Opsional: HP Android sungguhan bila tersedia (tidak dikerjakan saat 7.4 ditutup)

## Urutan setelah MVP

Tenggat pengumpulan final project: **awal Januari 2027**. Urutan (keputusan 9 Des 2026):

1. Tahap 2: B.2 → B.3 (sinkronisasi).
2. US-17 (Profil) + prototipe UI Premium (bagian "Setelah Tahap 2").
3. R2.1 bila sempat.
4. Persiapan presentasi: uji menyeluruh, slide, latihan demo.

Minggu terakhir sebelum pengumpulan tidak dipakai untuk fitur baru.

Alasan: fitur akun (US-01) adalah target pengumpulan final project dan pekerjaan terbesar,
jadi didahulukan. US-17 melengkapi fitur akun. R2.1 kecil, tidak mengubah database, jadi
menjadi pengisi bila waktu tersisa.

## Tahap 2 — Backend + login (repo terpisah `substrack-api`)

Lingkungan backend: Spring Boot + MySQL hanya berjalan lokal di MacBook, tanpa hosting.
Penilaian lewat presentasi. Konsekuensinya:

- Alamat server diatur dari satu tempat di aplikasi: iOS Simulator `localhost`, emulator
  Android `10.0.2.2`, iPhone asli memakai IP MacBook di jaringan yang sama.
- HTTP tanpa HTTPS hanya diizinkan untuk alamat lokal saat pengembangan (pengecualian sempit
  di konfigurasi Android dan iOS, bukan izin HTTP untuk semua alamat).
- Aplikasi tetap berfungsi offline bila server mati: data lokal Drift tetap bisa dibaca dan
  diubah, kegagalan jaringan ditampilkan sebagai pesan, bukan crash.

- [x] B.1 Spring Boot: skema MySQL, auth JWT, CRUD langganan, kategori, katalog
  (repo `substrack-api`, 330 test; rincian di `docs/architecture.md` bagian 7)
  - [x] B.1.0 Dokumen: nama repo, kontrak API, perbedaan skema dengan AFL 1 (diselesaikan
    bersama B.2.0)
  - [x] B.1.1 Kerangka Spring Boot 4.2.0 (Java 21, Maven Wrapper) + repo GitHub publik
  - [x] B.1.2 MySQL + Flyway: skema V1, seed V2 (6 kategori, 25 layanan katalog)
  - [x] B.1.3 Register akun
  - [x] B.1.4 Login, JWT HS256 (7 hari), `GET /auth/me`
  - [x] B.1.5 Endpoint kategori dan katalog
  - [x] B.1.6 Baca langganan dengan isolasi pemilik (milik orang lain = 404)
  - [x] B.1.7 Tambah langganan: validasi aturan bisnis, `clientRef` idempoten
  - [x] B.1.8 Ubah dan hapus langganan, deteksi bentrok lewat `version` (409)
  - [x] B.1.9 Siap demo: README, Swagger UI, `scripts/demo.sh`, akses iPhone lewat hotspot
- [x] B.2 Flutter: layar login/register (US-01), flutter_secure_storage, Dio + interceptor.
  Keputusan K1–K7: `docs/progress.md` (entri B.2.0). Setiap tugas diuji di iOS Simulator dan
  emulator Android; iPhone asli hanya oleh pemilik project
  - [x] B.2.0 Dokumen: rincian B.2 di roadmap, architecture.md (nama `substrack-api`, kontrak
    API, folder, rute, package), keputusan K1–K7 dan ringkasan B.1 di progress.md
  - [x] B.2.1 `dio`; alamat server dari satu tempat (`api_config.dart` + `--dart-define`
    `API_BASE_URL`); `ApiClient`; izin HTTP lokal sempit (iOS `NSAllowsLocalNetworking` +
    `NSLocalNetworkUsageDescription`, Android `network_security_config` di source set debug);
    `ServerHealthService` + baris "Server … [Cek server]" di alat debug Pengaturan;
    `scripts/run_device.sh` (membaca IP Mac saat dijalankan)
  - [x] B.2.2 `ApiError` dari ProblemDetail, `DioException` jaringan → `ServerUnreachable`;
    `sealed class AuthFailure`
  - [x] B.2.3 `flutter_secure_storage`; `TokenStorage` + `SecureTokenStorage` + penanda instal
    ulang (`auth_installed` di shared_preferences); `FakeTokenStorage` di helper test
  - [x] B.2.4 `AuthRepository` + `RemoteAuthRepository` (register, login, restoreSession,
    fetchProfile, logout)
  - [x] B.2.5 `AuthSessionNotifier`, `LoginViewModel`, `LoginScreen`, rute `/login` (belum
    ada redirect); kecualikan file `shared_prefs` milik flutter_secure_storage dari Auto Backup
    Android (`data_extraction_rules.xml` + `backup_rules.xml`) setelah nama filenya dipastikan
    di emulator sesudah login pertama (ditunda dari B.2.3); `test/fakes/fake_auth_repository.dart`
    + parameter `authRepository` di helper test (ditunda dari B.2.4, dibentuk sesuai kebutuhan
    test ViewModel)
  - [x] B.2.6 `RegisterViewModel`, `RegisterScreen`, rute `/register`, daftar → login otomatis
  - [x] B.2.7 Redirect go_router + `/loading`; pemulihan sesi saat start; bagian "Akun" +
    "Keluar" di Pengaturan; helper test bawaan **sudah masuk** (test lama lulus tanpa diubah)
  - [x] B.2.8 `AuthInterceptor` (token + 401 `UNAUTHORIZED`); `GET /auth/me` di latar
    belakang saat start; banner "Sesi … berakhir" di layar login. Interceptor **tidak boleh
    menimpa header `Authorization` yang sudah ada**: `fetchProfile` (B.2.4) memasang token
    sesinya sendiri lewat `Options`
  - [x] B.2.9 Uji acceptance US-01 + `docs/manual_test_auth.md` (iOS Simulator dan emulator
    Android); test alur US-01 utuh di `app_router_test`; matriks US-01 di
    `acceptance_test_mvp.md` bagian 4; README (backend dan alur akun). Uji iPhone dipisah ke
    B.2.H (keputusan 9 Des 2026)
- [x] B.2.H Uji US-01 di iPhone asli lewat hotspot (oleh pemilik, segera setelah 7.4 ditutup):
  `docs/manual_test_auth.md` bagian 4. Build debug di iPhone iOS 27 tertutup saat pindah ke
  latar belakang, jadi memakai `./scripts/run_device.sh --release`.
  **Digabung dengan B.3.H dalam satu sesi** (keputusan B.3.7, 10 Des 2026): build sekarang
  sudah memuat B.3, jadi memasangnya sekaligus memigrasikan dan mengunggah data iPhone.
  Persiapan data demo (`docs/manual_test_sync.md` 4.1) dikerjakan lebih dulu; B.3.H langsung
  setelah MTA bagian 4. *Selesai 11 Des 2026: MTA-01 … MTA-13 lulus di iPhone 16 Pro (iOS 27.2.1)*
- [x] B.3 Sinkronisasi langganan *(selesai 11 Des 2026)*: HP lebih dulu dengan antrean kirim, unggah data lokal saat
  pertama masuk, keluar menghapus data dari HP. Dibangun untuk semua pengguna tanpa pembatasan
  premium. Keputusan S1–S10: `docs/progress.md` (entri B.3.0); rancangan:
  `docs/architecture.md` 7.4; kriteria SY-1 … SY-16: `docs/requirements.md` bagian 3.
  `substrack-api` tidak diubah; tidak ada package baru. Ukuran: K ≤ ½ hari, S ± 1 hari,
  B 1–2 hari. Setiap tugas diakhiri seperti B.2 (build_runner, format, analyze, test,
  ringkasan, roadmap, progress, uji manual di iOS Simulator dan emulator Android oleh pemilik).
  Target selesai sekitar 20 Des 2026
  - [x] B.3.0 (K) Dokumen: keputusan S1–S10 dan S7 menggantikan K3 (progress, architecture 8),
    architecture 7.4 ditulis ulang (local-first, kolom sinkron, alur, konflik, keluar, penjaga
    ganti akun, server sumber kebenaran), rincian roadmap ini, kriteria SY di requirements,
    pemeriksaan risiko R4 (aturan aplikasi vs CHECK dan DTO `substrack-api`)
  - [x] B.3.1 (S) Migrasi Drift v1 → v2 + snapshot skema v1 (`drift_dev make-migrations`);
    `LocalSubscriptionRepository` mengisi `clientRef`/`syncState`; hapus baris terkirim =
    tombstone; `watchAll`/`getById` menyembunyikan tombstone; test ID seed kategori dan katalog
    sama dengan `V2__seed.sql` (temuan R4). Test: migrasi v1 → v2 dengan data (SY-15); setiap
    operasi menandai status yang benar; test lama repository lulus tanpa diubah
  - [x] B.3.2 (S) `SubscriptionDto` (JSON manual, enum huruf besar, null dikirim eksplisit) +
    `SubscriptionApi` (GET daftar, POST, PUT, DELETE) + pemetaan error (404, 409, 400). Test:
    bolak-balik dengan contoh `SubscriptionExamples` backend; setiap kode status lewat
    `FakeHttpAdapter`; contoh data MTR/AT diperiksa dengan aturan server (R4).
    **Tambahan (disetujui 10 Des 2026):** `SubscriptionApi.fetchOne` (`GET /{id}`), karena
    penanganan 409 di architecture.md 7.4.4 langkah 1 perlu membaca isi server satu baris
  - [x] B.3.3 (B) `SubscriptionSyncService`: push antrean, satu putaran pada satu waktu,
    konflik (7.4.4). Test: offline; POST timeout lalu ulang tanpa duplikat (SY-3); POST 200
    dengan isi beda → PUT; 409 isi sama / beda (SY-5, SY-6); 404 saat PUT dan DELETE (SY-7);
    400 → `failed` (SY-8); 401 tidak menghapus antrean.
    **Tambahan (disetujui 10 Des 2026):** penanda `remoteVersion = -1` (POST terkirim, jawaban
    belum diterima) dan `requestNotSent` di `ApiUnreachable`/`RemoteUnreachable`; baris debug
    "Sinkronkan (debug)" di Pengaturan sampai pemicu B.3.5 ada
  - [x] B.3.4 (S) Pull + penggabungan + `rescheduleAll`. Test: tambah/ubah/hapus dari server
    (SY-4); baris belum terkirim tidak ditimpa (SY-9); ID lokal tetap; pengingat dijadwalkan
    ulang; server kosong → baris `synced` terhapus (SY-16).
    **Keputusan (disetujui 10 Des 2026):** `syncAndPull()` untuk kode aplikasi, `sync()` = push
    saja (`@visibleForTesting`); baris tarikan yang dimajukan rutinitas harian dikirim lewat
    satu ulangan; "ditarik/dihapus" di baris debug hanya bila > 0
  - [x] B.3.5 (S) Pemicu (masuk, buka setelah rutinitas, resume, debounce setelah perubahan);
    unggah pertama dan pemberitahuannya (SY-2); bagian Akun: "Sinkronkan sekarang",
    "Terakhir disinkronkan", jumlah belum terkirim/gagal (SY-10). Test: ViewModel status
    sinkron; pemicu tidak menumpuk; widget bagian Akun (Android dan iOS).
    **Keputusan (disetujui 10 Des 2026):** satu pintu `SyncTrigger`; debounce lewat `onChanged`
    di `SchedulingSubscriptionRepository`; batas resume dihitung dari putaran terakhir oleh
    pemicu mana pun dan tidak berlaku bila putaran terakhir berhenti; N di SY-2 ditambahkan
    sampai putaran tuntas pertama; pemicu otomatis mati di helper test (`autoSync`); baris
    debug dipertahankan sampai B.3.7
  - [x] B.3.6 (S) Keluar: kirim dulu, dialog bila antrean tidak kosong, hapus lokal +
    `cancelAll` (SY-11, SY-12); 401 tidak menghapus (SY-13); `lastUserId` (SY-14). **Mengubah
    test K3 lama** (`app_router_test` keluar lalu masuk lagi, `settings_screen_test` teks
    dialog, `auth_session_view_model_test` group `signOut` bila memeriksa data lokal), masing-
    masing disebut di laporan; `session_expiry_test` K3 lulus tanpa diubah. Menyesuaikan
    `manual_test_auth.md` MTA-07, MTA-10, MTA-12(e) dan merujuk catatan "server sumber
    kebenaran"
    **Keputusan (disetujui 10 Des 2026):** N di dialog = belum terkirim + gagal disinkronkan;
    batas putaran Keluar 15 detik (+ request yang sedang berjalan); penahan sinkronisasi di
    `SubscriptionSyncService.pause`; penjaga ganti akun sebelum `signedIn` (Batal →
    "Masuk dibatalkan. Data akun sebelumnya tetap di HP ini."); sesi yang dipulihkan untuk
    akun selain `last_user_id` ditolak, `last_user_id` kosong → diadopsi
  - [x] B.3.7 (S) Uji menyeluruh: `docs/manual_test_sync.md` (dua perangkat = iOS Simulator +
    emulator Android di akun yang sama, offline, konflik, migrasi dari data tahap 1, catatan
    "server sumber kebenaran"); matriks SY di `acceptance_test_mvp.md`. Test alur sinkron
    utuh: dua "perangkat" = dua database dan satu server palsu, termasuk server kosong.
    **Keputusan (disetujui 10 Des 2026):** baris "Sinkronkan (debug)" dihapus beserta
    ViewModel dan test-nya (diganti test "Sinkronkan sekarang"); `remoteId` yang dipakai ulang
    setelah database server dibuat ulang dan HP dari B.3.5 tanpa `last_user_id` dicatat
    sebagai batasan yang diketahui (architecture.md 7.4.6, 7.4.7); MTS-01 memakai build tahap
    1 sungguhan di emulator.
    **Temuan MTS-06 (10 Des 2026, diperbaiki):** "Sinkronkan sekarang" menyingkirkan
    pemberitahuan "… dari perangkat lain" dengan `hideCurrentSnackBar`; centang B.3.7 dan B.3
    dicabut sampai MTS ulang lulus; MTS-06 ulang sampai MTS-13 lulus, dicentang lagi
  - [x] B.3.H Uji di iPhone asli lewat hotspot (oleh pemilik, digabung dengan B.2.H, langsung
    setelah MTA bagian 4): `docs/manual_test_sync.md` bagian 4. Data uji 7.4 dihapus dan
    diganti 4–6 langganan demo (termasuk satu trial dan satu tahunan) di build tahap 1 sebelum
    build baru dipasang; migrasi data itu (SY-15) dan unggah ke akun presentasi (SY-2).
    *Selesai 11 Des 2026: 5 langganan demo terunggah ke akun presentasi `demo@substrack.com`*
  - Bila waktu sempit, dipangkas berurutan: (1) tarik layar di daftar, (2) pemicu resume,
    (3) pemberitahuan konflik dan "dihapus di perangkat lain" (cukup log), (4) "Terakhir
    disinkronkan" dan jumlah gagal, (5) debounce (kirim langsung).
  - **Jangan dipangkas:** `clientRef` (anti-duplikat), test migrasi Drift, dialog sebelum
    menghapus antrean yang belum terkirim, pembatalan pengingat saat keluar, aturan "isi sama
    → ambil version", penjaga ganti akun setelah 401 (`lastUserId`).
  - B.3 minimal bila benar-benar terdesak: B.3.1–B.3.4, pemicu "setelah masuk" dan "saat
    dibuka", keluar = kirim lalu hapus dengan dialog, penjaga ganti akun

## Setelah Tahap 2 — Profil dan prototipe Premium

Rincian: `docs/requirements.md` bagian 6 (US-17 dan prototipe Premium).

- [x] P.1 US-17 Profil: ubah nama tampilan, email, password (setelah B.3). Keputusan P1–P11,
  T1, T2: `docs/progress.md` (entri P.1.0); rancangan: `docs/architecture.md` 7.5 dan tata
  letak final 7.3; kriteria PR-1 … PR-9: `docs/requirements.md` US-17. Tidak ada package
  baru dan tidak ada migrasi Drift. Ukuran: K ≤ ½ hari, S ± 1 hari, B 1–2 hari. Setiap tugas
  diakhiri seperti B.3 (build_runner, format, analyze, test aplikasi, `./mvnw test` untuk
  backend, ringkasan, roadmap, progress, uji manual di iOS Simulator dan emulator Android).
  Backend dulu (P.1.1–P.1.2) supaya aplikasi diuji terhadap server sungguhan sejak P.1.3;
  P.1.5 boleh dikerjakan sebelum P.1.4. Target selesai sekitar 17–18 Des 2026
  - [x] P.1.0 (K) Dokumen: keputusan P1–P11, T1, T2 dan lima catatan revisi (progress);
    US-17 PR-1 … PR-9 (requirements); kontrak tiga endpoint, kode error, pencabutan token,
    `displayName` di `AuthSession`, pause/resume sinkron, rute dan ViewModel Profil
    (architecture 7.5); tata letak final Pengaturan (architecture 7.3, menggantikan catatan
    "sementara"); rincian ini; rencana V3 dan endpoint di README/AGENTS.md `substrack-api`
  - [x] P.1.1 (S, repo `substrack-api`) V3 (`display_name`, `password_changed_at`, CHECK
    `chk_users_display_name`); `User` + `UserResponse.displayName`; `CurrentUser` memakai
    `findById` dan menolak `iat < password_changed_at`; `GET /auth/me` lewat `CurrentUser`.
    **Langkah wajib sebelum backend V3 pertama kali dijalankan pada database `substrack`:**
    `mysqldump substrack > ~/Documents/project/_review/substrack_sebelum_v3.sql`, lalu
    pastikan file tidak kosong dan memuat `demo@substrack.com` (`grep -c`). Risiko R1, R2.
    Test: CHECK nama; token dengan `password_changed_at = NULL` tetap sah (ditulis pertama);
    batas detik (`iat == changed_at` lolos, `iat < changed_at` ditolak); semua test lama lulus.
    *Selesai 11 Des 2026* (365 test). Penyimpangan yang disetujui: `CurrentUser` memakai
    `findStatusPasswordById` (query kolom), bukan `findById`; `mysqldump` dengan table lock
    dan `--set-gtid-purged=OFF`. Lihat `progress.md` entri P.1.1
  - [x] P.1.2 (S, repo `substrack-api`) `PATCH /auth/me`, `PUT /auth/me/email`,
    `PUT /auth/me/password` + DTO + service + Swagger + README. Risiko R3. Test (±35):
    nama (isi, trim, kosong → null, 50/51, baris baru, tanpa token); email (berhasil lalu
    login dengan email baru, normalisasi, email sama → 200, dipakai → 409, password salah →
    400, password salah **dan** email dipakai → 400, token lama tetap sah); password
    (token baru lolos, token lama 401 di `/auth/me` dan `/subscriptions`, password lama gagal
    login, 7/65 karakter/73 byte, sama dengan lama → 400, password salah → 400); password
    tidak tercetak di log. Bukti PR-2 … PR-7 sisi server.
    *Selesai 11 Des 2026* (365 → 440 test). Keputusan: `{}` = nama dihapus; U+2028/U+2029
    ikut ditolak; `ProfileService` + helper `EmailUnik`. Lihat `progress.md` entri P.1.2
  - [x] P.1.3 (S) `AuthSession.displayName` + pembacaan JSON lama; `AuthRepository`
    `updateDisplayName`/`changeEmail`/`changePassword`; `login`/`fetchProfile` membaca nama;
    `FakeAuthRepository` diperluas; `AuthSessionNotifier.profileUpdated`. Risiko **R4**.
    Test: JSON sesi format B.2.3 tanpa `displayName` tetap terbaca (test pertama); setiap
    kode status lewat `FakeHttpAdapter`; simpan hanya bila `userId` sama. Bukti PR-2, PR-8.
    *Selesai 11 Des 2026* (1543 → 1601 test). Keputusan K-a … K-e dan uji pasang-di-atas
    (emulator + Simulator): lihat `progress.md` entri P.1.3
  - [x] P.1.4 (B) `ProfileScreen` + tiga layar ubah + tiga ViewModel + rute
    `/settings/profile/…`; ganti password dua kolom dengan tombol mata (K6), Simpan di bawah
    form (T1); pause/resume sinkron saat ganti password. Risiko R6. Test: ViewModel (sukses,
    field error, offline, kirim ganda diabaikan); balapan ganti password dengan gate (tidak
    ada "Sesi berakhir"); widget Android + iOS, termasuk tombol mata dan tidak ada kolom
    "Ulangi password". Bukti PR-1 … PR-4, PR-6, PR-8, PR-9
    *Selesai 11 Des 2026* (1601 → 1688 test). Pintu masuk sementara: baris email di bagian
    Akun (K1). Keputusan K1–K5 dan perbaikan refresh router: lihat `progress.md` entri P.1.4
  - [x] P.1.5 (K) Tata letak final Pengaturan (architecture 7.3): kartu akun, pecah
    `AccountSection` (`AccountCard`, `SyncSection`, `SignOutTile`), Keluar ke bawah. **Tanpa
    baris Premium** (tetap P.2). Risiko R5. **Langkah wajib:** pindahkan dulu, jalankan
    `flutter test`, lalu laporkan setiap test lama yang gagal satu per satu (nama, penyebab,
    usulan ubahan) dan tunggu persetujuan sebelum mengubahnya. Ubahan yang diusulkan hanya
    cara menemukan elemen (misalnya `scrollUntilVisible`), bukan isi yang diperiksa. Bukti PR-1
    *Selesai 11 Des 2026* (1688 → 1717 test). Hanya satu test lama gagal (`find.text('Akun')`),
    diubah dengan izin khusus (D1); T2–T6 lulus tanpa gulir. Keputusan D1–D3 dan temuan
    transisi halaman: lihat `progress.md` entri P.1.5
  - [x] F.1 (S) Transisi halaman dan geser-balik iOS (perbaikan, pilihan A; temuan P.1.5).
    go_router 18 mencari `MaterialApp` dari `material_ui`, sedangkan aplikasi memakai
    `MaterialApp` dari `flutter/material.dart`, sehingga semua rute memakai `NoTransitionPage`
    sejak tugas 0.4: tidak ada animasi perpindahan di kedua platform dan tidak ada geser-balik
    di iOS. Perbaikan hanya di `lib/routing/app_router.dart`: `pageBuilder` yang mengembalikan
    `MaterialPage` (`flutter/material.dart`), tanpa package baru. **Rencana wajib memuat:**
    rute mana yang beranimasi dan mana yang tidak (perpindahan antartab dan pengalihan
    otomatis seperti Masuk → Beranda dan Keluar → Masuk tidak bergeser seperti push), dan
    daftar test lama yang mungkin terdampak animasi baru (R5). Test siap pakai di luar repo:
    `~/Documents/project/_review/ios_back_swipe_test.dart` (Profil, layar Nama, pembanding
    detail langganan, pengaman geser dari tengah; tiga gagal sebelum perbaikan)
    *Selesai 11 Des 2026* (1717 → 1733 test). Tidak ada test lama yang gagal. K1 shell dan K2
    Masuk ↔ Daftar memakai `NoTransitionPage`; backlog BL-APP-1. Lihat `progress.md` entri F.1
  - [x] P.1.6 (K) `docs/manual_test_profile.md` (MTP-01 …), matriks PR di
    `acceptance_test_mvp.md`; uji emulator + Simulator, termasuk dua perangkat untuk PR-7.
    Test alur: dua "perangkat" + server palsu yang mencabut token. Bukti PR-5, PR-7
    *Selesai 12 Des 2026* (1733 → 1737 test; backend 440).
    `profile_two_devices_test` (PR-5, PR-7) dan test widget PR-9 layar Email, keduanya lolos
    uji mutasi; matriks bagian 6; `architecture.md` 7.4 "bagian Akun" → "bagian
    Sinkronisasi". MTP dicocokkan dengan uji P.1.4/P.1.5/F.1 (tidak diulang); putaran
    susulan S-0 … S-4 (MTP-04 (b), tombol mata MTP-05, geser-balik Email/Password MTP-09)
    lulus 12 Des. Lihat `progress.md` entri P.1.6
  - [x] P.1.H Uji di iPhone asli (oleh pemilik), `manual_test_profile.md`
    bagian 4. **Akun `demo@substrack.com` tidak dikeluarkan dari iPhone** (Keluar menghapus
    data HP dan pengingat yang jatuh 14 Des 2026) **dan nama, email, serta password-nya tidak
    diubah.** Cakupan: pasang build P.1 di atas build B.3 tanpa menghapus aplikasi
    (`./scripts/run_device.sh --release`), sesi demo tetap masuk (R4) dan 5 langganan utuh;
    pengingat tetap terjadwal; kartu akun dan Profil akun demo; geser-balik dengan jari di
    Profil, layar Nama, Email, Password (dibuka lalu digeser tanpa menyimpan), dan detail
    langganan. Ubah profil dan dua perangkat cukup dibuktikan di emulator + Simulator.
    Pengingat: hanya cek izin di Pengaturan iOS → Notifikasi → SubsTrack (tanpa build debug);
    bukti akhir = notifikasi 14 Des muncul
    *Selesai 12 Des 2026* (iPhone 16 Pro, build release, Wi-Fi yang sama + kabel, bukan
    hotspot): sesi demo tetap masuk (R4), 5 langganan, kartu akun dan Profil, geser-balik
    dengan jari, izin notifikasi aktif; sidik demo sama. **Bukti akhir pengingat (notifikasi
    14 Des 2026) masih ditunggu.** Lihat `progress.md` entri P.1.H
  - Bila waktu sempit, dipangkas berurutan: (1) sapaan nama di Dashboard (memang tidak
    direncanakan), (2) lingkaran inisial di kartu akun (cukup ikon akun), (3) aturan "password
    baru harus berbeda", (4) P.1.5 tata letak final: sisip baris "Profil" di bagian Akun yang
    sekarang, dan tata letak final ditulis sebagai keputusan untuk P.2.
  - **Jangan dipangkas:** wajib password saat ini (AC1), "Email sudah digunakan" (AC2),
    pencabutan token (AC3), `password_changed_at` nullable (R1), pengecualian diri sendiri saat
    cek email unik (R3), pembacaan JSON sesi lama (R4), pause sinkron saat ganti password (R6),
    tombol mata di kolom password baru (pengganti "Ulangi password" menurut K6), dan cadangan
    `mysqldump` sebelum V3.
  - P.1 minimal: P.1.1–P.1.4 dengan baris "Profil" disisipkan di bagian Akun yang sekarang.
- [x] P.2 Prototipe UI "Upgrade ke Premium" (bersama atau setelah P.1): baris "SubsTrack
  Premium" di antara kartu akun dan Sinkronisasi (architecture.md 7.3) → halaman Upgrade (fitur, harga bulanan/tahunan, tombol "Upgrade" →
  dialog "Pembayaran tidak tersedia di versi demo"). Tanpa perubahan backend
  *Kode dan test selesai 12 Des 2026* (1737 → 1789 test); batas paket Gratis hanya informasi
  (pilihan A); tanpa ViewModel. Uji manual MPR-01 … MPR-12 lulus di emulator dan Simulator
  (`docs/manual_test_premium.md`). Lihat `progress.md` entri P.2
- [ ] P.3 Persiapan presentasi: uji menyeluruh, slide, latihan demo, penyesuaian teks
  proposal/laporan (admin tidak dikerjakan, US-17, model freemium)

## Rilis 2 — Should

- [ ] R2.1 US-08 tagihan 30 hari ke depan — tugas pertama Rilis 2, bila sempat setelah P.1 dan
  P.2 (lihat "Urutan setelah MVP"). Biayanya rendah (kalkulator tanggal sudah ada) dan kartunya
  ditempatkan paling atas di dashboard
- [ ] R2.2 US-03 pemilih layanan dari katalog
- [ ] R2.3 US-06 jeda/batalkan + filter Tidak Aktif (filter sudah dicicil di 5.2b)
  - [ ] Tombol "Aktifkan kembali" di detail langganan tidak aktif, lihat requirements.md bagian 6
- [ ] R2.4 US-09 kategori, filter, grafik fl_chart
- ~~R2.5 US-14, US-15 admin katalog dan kategori~~ — **tidak dikerjakan** (keputusan 9 Des
  2026): katalog dikelola lewat migrasi Flyway di `substrack-api`; kolom `role` dan klaim role
  di JWT dipertahankan. Lihat `docs/requirements.md` bagian 6

## Rilis 3 — Could

- [ ] R3.1 US-10 metode pembayaran · R3.2 US-11 ekspor PDF/CSV · R3.3 US-13 tautan pembatalan · R3.4 US-16 log aktivitas
