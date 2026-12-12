# Uji manual prototipe Premium (tugas P.2)

Satu putaran di **emulator Android** (`Medium_Phone`) dan **iPhone 16 Simulator**, dengan
server `substrack-api` lokal pada database `substrack`. Premium tidak memakai server; server
hanya dibutuhkan untuk mendaftar dan masuk dengan akun uji. Kebutuhan:
`docs/requirements.md` bagian 6 (prototipe UI Upgrade ke Premium), tata letak:
`docs/architecture.md` 7.3. Bukti otomatis ada di `docs/acceptance_test_mvp.md` bagian 7.

## 1. Persiapan

### 1.1 Server dan aplikasi

Sama dengan `manual_test_auth.md` 1.1: MySQL dan `./mvnw spring-boot:run` di folder
`substrack-api`, cek `curl http://localhost:8080/actuator/health`, lalu `flutter run` biasa di
kedua perangkat.

### 1.2 Akun uji

| Perangkat | Email | Password |
|---|---|---|
| Emulator Android | `uji.p2.emu@substrack.test` | `rahasia123` |
| iPhone 16 Simulator | `uji.p2.sim@substrack.test` | `rahasia123` |

Didaftarkan lewat layar Daftar di aplikasi. **Akun `demo@substrack.com` tidak dipakai untuk
langkah apa pun.**

### 1.3 Sebelum mulai (di Mac)

1. Tidak ada akun sisa uji: `SELECT id, email FROM users WHERE id >= 26;` → 0 baris.
2. Catat sidik akun demo (baris `users` termasuk hash password, `display_name`,
   `password_changed_at`, dan 5 langganannya) ke file di luar repo dengan izin 600. Hash tidak
   pernah ditampilkan; yang dilaporkan hanya SAMA/BEDA.

## 2. Langkah uji

| ID | Langkah | Hasil yang diharapkan | Android | iOS |
|---|---|---|---|---|
| MPR-01 | Buka tab Pengaturan. Lalu gulir sampai paling bawah, ketuk Keluar, pilih **Batal**. | Baris "SubsTrack Premium" (ikon, subjudul "Multi-perangkat, ekspor, analisis", chevron) tepat di bawah kartu akun, di atas "Sinkronisasi". Setelah digulir sampai bawah, baris Keluar **utuh di atas tab bawah** dan bisa diketuk: dialog "Keluar dari akun?" muncul; Batal → tetap masuk. | ✅ | ✅ |
| MPR-02 | Ketuk baris Premium. | Layar bergeser masuk (Android: transisi Material; iOS: dari kanan). Tab bawah tetap terlihat. | ✅ | ✅ |
| MPR-03 | Periksa isi layar, lalu ganti Bulanan ⇄ Tahunan. | Tiga keunggulan (sinkronisasi beberapa perangkat, ekspor PDF/CSV, analisis per kategori) dan keterangan paket Gratis. Harga berganti "Rp12.900 per bulan" ⇄ "Rp99.000 per tahun". Segmen bergaya Cupertino di iOS, Material di Android. Tidak ada "Segera hadir". | ✅ | ✅ |
| MPR-04 | Ketuk "Upgrade". | Dialog "Pembayaran tidak tersedia di versi demo", isi "Ini versi demo untuk presentasi. Tidak ada tagihan, dan status akun tidak berubah.", satu tombol "Mengerti". Android: dialog Material (rata kiri, tombol teks di kanan bawah). iOS: dialog Cupertino (di tengah, tombol dipisah garis). | ✅ | ✅ |
| MPR-05 | Ketuk "Mengerti". Android: buka lagi, tutup dengan tombol kembali sistem. | Dialog tertutup, tetap di layar Premium, pilihan paket tidak berubah, tanpa snackbar. | ✅ "Mengerti" dan ◁ | ✅ |
| MPR-06 | Kembali ke Pengaturan dan Beranda. | Kartu akun, jumlah langganan, dan "Terakhir disinkronkan" tidak berubah. | ✅ | ✅ |
| MPR-07 | Kembali dari Premium. Android: panah AppBar, lalu (buka lagi) tombol kembali sistem. iOS: tombol "<", lalu (buka lagi) geser dari tepi kiri; geser dari tengah layar. | Kembali ke Pengaturan. Di iOS, geser dari tengah tidak menutup Premium. | ✅ panah AppBar dan ◁ | ✅ "‹" dan geser dari tepi kiri; seret dari tengah tidak menutup |
| MPR-08 | Matikan server (`manual_test_auth.md` 1.5), ulangi MPR-02 … MPR-05, nyalakan lagi. | Semuanya tetap berjalan tanpa pesan error. | ✅ | ✅ |
| MPR-09 *(opsional)* | TalkBack (Android) / VoiceOver atau Accessibility Inspector (iOS). | Baris Premium dibacakan sekali sebagai tombol dengan petunjuk "Membuka halaman Premium"; ikon tidak dibacakan; segmen menyebut status terpilih; "Upgrade" tombol; judul dialog dibacakan. | — dilewati | — dilewati |
| MPR-10 | Huruf terbesar. Android: Settings → Display → Font size maksimum. iOS: Settings → Accessibility → Display & Text Size → Larger Text maksimum. Ulangi MPR-01, MPR-03, MPR-04. | Tidak ada teks terpotong atau garis kuning-hitam; layar bisa digulir sampai "Upgrade"; dialog terbaca dan tombolnya bisa diketuk. Kembalikan ukuran huruf sesudahnya. | ✅ | ✅ |
| MPR-11 | Mode gelap di kedua platform; buka Pengaturan, Premium, dan dialog. | Teks dan ikon tetap kontras. | ✅ | ✅ |
| MPR-12 | Penutup (di Mac): tampilkan id dan email akun uji, hapus dengan `DELETE FROM users WHERE id IN (…)`; bandingkan sidik demo dengan 1.3; hapus file sidik. | 0 akun ber-`id` ≥ 26; sidik demo SAMA. | ✅ id 42, 43 dihapus (0 langganan); 0 akun `id` ≥ 26; sidik demo SAMA | ✅ |

## 3. Hasil

Putaran 12 Des 2026 (pemilik menjalankan MPR-01 … MPR-11; agent menyiapkan dan menutup),
build kerja P.2 sebelum commit, `flutter run` debug di emulator `Medium_Phone` (Android 16,
API 36) dan iPhone 16 Simulator (iOS 18.6).

- Persiapan: backend `substrack-api` pada database `substrack` (V3, tanpa migrasi baru),
  health `UP`; sebelum uji 0 akun `id` ≥ 26, 6 akun, sidik demo dicatat (1 baris user,
  5 langganan). Kedua perangkat membuka layar Masuk dengan "Sesi tidak valid…" karena akun
  uji P.1.6 sudah dihapus; ini perilaku yang benar (B.2.8), bukan temuan.
- Akun uji `uji.p2.emu@substrack.test` (id 42) dan `uji.p2.sim@substrack.test` (id 43)
  didaftarkan lewat layar Daftar. Akun demo tidak dipakai.
- MPR-01 … MPR-08, MPR-10, MPR-11 lulus di kedua platform, termasuk pemeriksaan tambahan
  MPR-01 (Keluar utuh di atas tab bawah setelah digulir, dialog lalu Batal). MPR-08: backend
  dimatikan agent (port 8080 kosong) dan tidak dinyalakan lagi. MPR-09 dilewati (opsional,
  pembaca layar dijaga test otomatis). Ukuran huruf dan tema dikembalikan pemilik.
- MPR-12: id 42 dan 43 dihapus dengan `DELETE` langsung di MySQL (0 langganan, 0 langganan
  yatim); 0 akun `id` ≥ 26, 6 akun; sidik demo **SAMA**; file sidik dihapus. Kedua
  `flutter run` dihentikan; emulator dan Simulator tetap menyala.
