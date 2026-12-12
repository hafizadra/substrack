# Uji manual Profil: nama, email, password (US-17, tugas P.1.6)

Satu putaran berurutan (MTP-xx) di **emulator Android** (perangkat A) dan **iOS Simulator**
(perangkat B), dengan server `substrack-api` lokal pada database `substrack`. Langkah
melanjutkan keadaan langkah sebelumnya, jadi urutannya jangan diubah. Matriks PR-1 … PR-9 dan
bukti otomatisnya ada di `docs/acceptance_test_mvp.md` bagian 6; dokumen ini hanya berisi
langkah manual.

Uji di iPhone asli (P.1.H) ada di bagian 4 dan dijalankan pemilik project dengan aturan yang
lebih ketat: akun presentasi di iPhone tidak dikeluarkan dan tidak diubah.

## 1. Persiapan

### 1.1 Server dan aplikasi

Sama dengan `manual_test_auth.md` 1.1: MySQL dan `./mvnw spring-boot:run` di folder
`substrack-api`, cek `curl http://localhost:8080/actuator/health`, lalu `flutter run` biasa di
kedua perangkat. Server dimatikan dan dinyalakan seperti `manual_test_auth.md` 1.5.

### 1.2 Akun uji

| Perangkat | Email awal | Email setelah MTP-07 | Password awal | Password setelah MTP-08 |
|---|---|---|---|---|
| A (emulator) | `uji.p16.emu@substrack.test` | `uji.p16b.emu@substrack.test` | `rahasia1` | `rahasia2` |
| B (Simulator) | `uji.p16.sim@substrack.test` (sampai MTP-08) | — | `rahasia1` | — |

Bila putaran diulang, pakai email baru (tambah angka). **Akun `demo@substrack.com` tidak
dipakai untuk langkah apa pun**, termasuk sebagai "akun lain" di MTP-04.

### 1.3 Sebelum mulai (di Mac)

1. Tidak ada akun sisa uji P.1: `SELECT id, email FROM users WHERE id >= 26;` → 0 baris
   (6 akun ber-`id` < 26 berasal dari sebelum V3, termasuk akun demo).
2. Catat sidik akun demo (baris `users` termasuk hash password, `display_name`,
   `password_changed_at`, dan 5 langganannya) ke file di luar repo dengan izin 600. Hash
   tidak pernah ditampilkan; yang dilaporkan hanya SAMA/BEDA.

## 2. Langkah uji

| ID | PR | Langkah | Hasil yang diharapkan | Android | iOS |
|---|---|---|---|---|---|
| MTP-01 | PR-1 | Daftar akun uji di masing-masing perangkat. Buka tab Pengaturan, ketuk kartu akun paling atas. | Kartu: inisial "U", judul email, subjudul "Atur profil". Profil: baris Nama "Belum diisi", Email berisi email akun, "Ubah password"; tab bawah tetap terlihat. | ✅ P.1.4 M1, P.1.5 M1 | ✅ P.1.4 M1, P.1.5 M1 |
| MTP-02 | PR-2 | Profil → Nama: (a) ketik 51 karakter, Simpan. (b) "Budi Santoso", Simpan. (c) Buka lagi, kosongkan, Simpan. | (a) "Nama maksimal 50 karakter" di bawah kolom, tetap di layar. (b) Kembali ke Profil, SnackBar "Nama disimpan."; kartu: inisial "B", judul nama, subjudul email. (c) Kartu kembali ke email + "Atur profil". | ✅ P.1.4 M2, P.1.5 M2–M3 | ✅ P.1.4 M2, P.1.5 M2–M3 |
| MTP-03 | PR-3 | Profil → Email: email baru apa saja, (a) password saat ini kosong, Simpan; (b) password salah, Simpan. Profil → Ubah password: password saat ini salah, password baru `rahasia9`, Simpan. | (a) "Password saat ini wajib diisi" di bawah kolomnya. (b) "Password saat ini salah" di bawah kolomnya, email tidak berubah. Ganti password: "Password saat ini salah", tetap masuk. | ✅ P.1.4 M3, M4 | ✅ P.1.4 M3, M4 |
| MTP-04 | PR-4 | Di A: Profil → Email: (a) email akun B, password benar, Simpan. (b) Email sendiri dengan huruf besar dan spasi di tepi. | (a) "Email sudah digunakan" di bawah kolom email, isian tetap, email tidak berubah. (b) Simpan tetap nonaktif (tidak ada perubahan). | ✅ (a) P.1.4 M3; (b) S-1 | ✅ (a) P.1.4 M3; (b) S-1 |
| MTP-05 | PR-6 | Profil → Ubah password: password saat ini benar, password baru (a) `rahasia` (7 karakter); (b) `rahasia1` (sama dengan lama). Ketuk tombol mata di kolom password baru. | (a) "Password minimal 8 dan maksimal 64 karakter" di bawah kolom password baru. (b) "Password baru harus berbeda dari password saat ini" (dari server). Tombol mata menampilkan/menyembunyikan isi. Hanya dua kolom, tanpa "Ulangi password". | ✅ (a)(b) P.1.4 M4; tombol mata S-2 | ✅ (a)(b) P.1.4 M4; tombol mata S-2 |
| MTP-06 | PR-9, K2 (P.1.4) | Matikan server. (a) Ubah nama, Simpan. (b) Ganti password `rahasia1` → `rahasia2`, Simpan. Nyalakan server, ketuk Simpan lagi di (a). | (a) "Server tidak dapat dihubungi…" di atas tombol, isian tetap. (b) Pesan yang sama ditambah "Tidak dapat memastikan password sudah diganti…", isian tetap; **jangan** ulangi (b). Setelah server menyala, (a) tersimpan. | ✅ P.1.4 M5 | ✅ P.1.4 M5 |
| MTP-07 | PR-5 | Di A: tambah satu langganan, tunggu tersinkron. Profil → Email: `uji.p16b.emu@substrack.test`, password `rahasia1`, Simpan. Keluar. Masuk dengan email lama, lalu dengan email baru. | "Email diganti.", kartu menampilkan email baru. Keluar: data HP terhapus (S7). Email lama: "Email atau password salah". Email baru: masuk **tanpa dialog ganti akun**, langganan ditarik lagi. | ✅ P.1.4 M8 | ✅ P.1.4 M8 |
| MTP-08 | PR-7, PR-8 | B: Keluar, masuk ke `uji.p16b.emu@` (`rahasia1`), tunggu langganan tertarik. A: Profil → Ubah password `rahasia1` → `rahasia2`. **Setelah itu** di B: ubah harga langganan, Simpan. | A: "Password diganti. Perangkat lain perlu masuk lagi.", tetap masuk. B: ±2 detik setelah Simpan keluar ke layar Masuk dengan "Sesi tidak valid atau sudah berakhir…". B masuk dengan `rahasia1` → ditolak; dengan `rahasia2` → masuk tanpa dialog ganti akun, harga baru terkirim (terlihat di A setelah "Sinkronkan sekarang"). | ✅ P.1.4 M6 | ✅ P.1.4 M6 |
| MTP-09 | F.1 | iOS: di Profil, layar Nama, Email, dan Password, geser dari tepi kiri tanpa menyimpan (mouse di Simulator). Android: tombol/gestur kembali di layar yang sama. | Kembali satu tingkat (layar ubah → Profil → Pengaturan); isian yang belum disimpan hilang tanpa dialog (BL-APP-1, dicatat saja). | ✅ Profil dan Nama: P.1.5 M2 (tombol kembali); Email dan Password: tombol ◁ di S-1, S-2 | ✅ Profil dan Nama: F.1 T5, T6; Email dan Password: S-3 |
| MTP-10 | — | Penutup (di Mac): hapus akun uji dengan `DELETE FROM users WHERE id IN (…)` setelah id dan email ditampilkan; bandingkan sidik demo dengan 1.3; hapus file sidik. | 0 akun ber-`id` ≥ 26; sidik demo SAMA. | ✅ P.1.4, P.1.5, F.1, P.1.6 | ✅ P.1.4, P.1.5, F.1, P.1.6 |

Catatan:

- R6 (HP yang mengganti password tidak ikut keluar karena sinkron berjalan) dan bacaan
  pembaca layar kartu akun **cukup dibuktikan test otomatis** yang sudah lolos uji mutasi
  (keputusan P.1.6). Percobaan dengan tangan di P.1.4 tidak bisa memastikan balapan terjadi.
- Kolom Android/iOS berisi rujukan ke uji manual yang sudah dijalankan (bagian 3), termasuk
  putaran susulan S-0 … S-4 (3.1, 12 Des 2026).

## 3. Hasil

Keputusan pemilik (11 Des 2026, P.1.6): putaran MTP tidak diulang dari awal, karena kode
aplikasi tidak berubah sejak uji manual F.1 (P.1.6 hanya menambah test dan dokumen). Setiap
MTP dicocokkan dengan uji manual yang sudah tercatat di `progress.md`. Semua rujukan di bawah
dijalankan **11 Des 2026** di emulator Android Medium_Phone (API 36) dan iPhone 16 Simulator
(iOS 18.6) pada database `substrack` dengan akun uji sementara (sudah dihapus).

| MTP | Rujukan | Yang tercatat | Status |
|---|---|---|---|
| MTP-01 | P.1.4 M1; P.1.5 M1 | PR-1; kartu paling atas dengan inisial, email, "Atur profil", urutan bagian | ✅ |
| MTP-02 | P.1.4 M2; P.1.5 M2–M3 | 50 diterima, 51 ditolak, kosong = NULL di database; kartu menampilkan nama, emoji utuh, kembali ke email setelah dikosongkan | ✅ |
| MTP-03 | P.1.4 M3, M4 | PR-3 di layar Email (M3) dan layar Password (M4) | ✅ |
| MTP-04 | P.1.4 M3; S-1 | (a) PR-4 dengan akun lain `uji.p14.lain@`. (b) Simpan tetap nonaktif untuk email sendiri dengan huruf besar dan dengan spasi di tepi (S-1, 12 Des, kedua perangkat) | ✅ |
| MTP-05 | P.1.4 M4; S-2 | PR-6, termasuk "Password baru harus berbeda…" dari server. Hanya dua kolom; tombol mata di setiap kolom hanya membuka/menutup kolomnya sendiri (S-2, 12 Des, kedua perangkat) | ✅ |
| MTP-06 | P.1.4 M5 | PR-9 + K2 dengan server dimatikan | ✅ |
| MTP-07 | P.1.4 M8 | PR-5: email lama ditolak, data ditarik lagi tanpa dialog | ✅ |
| MTP-08 | P.1.4 M6 | PR-2 lintas perangkat, PR-7 (B keluar dengan pemberitahuan, perubahan B terkirim setelah masuk dengan password baru), PR-8 | ✅ |
| MTP-09 | P.1.5 M2; F.1 T5, T6; S-3 | iOS: geser-balik di Profil (F.1 T5) dan layar Nama (F.1 T6) pada iPhone 16 Simulator 11 Des; layar Email dan Ubah password kembali ke Profil, Profil kembali ke Pengaturan dengan tab bawah tetap terlihat (S-3, 12 Des). Android: tombol kembali sistem dari layar Nama dan Profil (P.1.5 M2); dari layar Email dan Ubah password kembali ke Profil dengan tombol ◁ (S-1, S-2, 12 Des) | ✅ |
| MTP-10 | P.1.4, P.1.5, F.1; P.1.6 | Akun uji dihapus dengan DELETE, sidik demo sama; P.1.6: 0 akun `id` ≥ 26, sidik sama dengan cadangan sebelum V3 | ✅ |

### 3.1 Putaran susulan (oleh pemilik)

Dijalankan pemilik 12 Des 2026 (emulator Medium_Phone dan iPhone 16 Simulator, build debug,
database `substrack`). Hanya sub-langkah yang belum pernah diuji. Persiapan seperti 1.1 dan 1.3; akun uji
`uji.p16.emu@substrack.test` (emulator) dan `uji.p16.sim@substrack.test` (Simulator), password
`rahasia1`. Setiap langkah di kedua perangkat.

| ID | Langkah | Hasil yang diharapkan | Android | iOS |
|---|---|---|---|---|
| S-0 | Daftar akun uji, buka Pengaturan → ketuk kartu akun. | Profil terbuka. | ✅ `uji.p16.emu@` | ✅ `uji.p16.sim@` |
| S-1 (MTP-04 b) | Profil → Email. Ganti isi kolom menjadi email sendiri dengan huruf besar dan spasi di tepi, misalnya ` UJI.P16.EMU@substrack.test `. Isi password saat ini `rahasia1`. | Tombol Simpan **tetap nonaktif**. Kembali ke Profil tanpa menyimpan. | ✅ | ✅ |
| S-2 (MTP-05) | Profil → Ubah password. Ketik `abc12345` di kolom password baru, ketuk ikon mata, lalu ketuk lagi. | Layar hanya punya dua kolom (Password saat ini, Password baru), tanpa "Ulangi password". Ketukan pertama menampilkan `abc12345`, ketukan kedua menyembunyikannya lagi. Kembali tanpa menyimpan. | ✅ ikon mata tiap kolom hanya membuka/menutup kolomnya sendiri | ✅ sama |
| S-3 (MTP-09) | iOS: dari Profil buka layar Nama, ketik beberapa huruf, geser dari tepi kiri. Ulangi di layar Email dan Ubah password. Terakhir geser dari tepi kiri di Profil. Android: langkah yang sama dengan tombol/gestur kembali. | Setiap layar ubah kembali ke **Profil** (bukan Pengaturan); Profil kembali ke Pengaturan, tab bawah tetap terlihat; isian yang belum disimpan hilang tanpa dialog (BL-APP-1); nama dan email tidak berubah. | ✅ tombol ◁ dari layar Email dan Ubah password ke Profil (dijalankan di S-1, S-2) | ✅ Email dan Ubah password → Profil; Profil → Pengaturan, tab bawah tetap |
| S-4 | Penutup seperti MTP-10. | 0 akun `id` ≥ 26; sidik demo SAMA. | ✅ id 40, 41 dihapus (0 langganan); 0 akun `id` ≥ 26; sidik demo SAMA | ✅ |

## 4. iPhone asli lewat hotspot (P.1.H, oleh pemilik)

Aturan (11 Des 2026):

- Akun `demo@substrack.com` **tidak dikeluarkan** dari iPhone. Keluar menghapus data di HP
  dan membatalkan pengingat, termasuk pengingat demo yang jatuh 14 Desember 2026.
- Nama, email, dan password akun demo **tidak diubah**. Layar ubah hanya dibuka lalu ditutup
  dengan geser-balik, tanpa Simpan.
- Ubah nama, email, password, dan dua perangkat (PR-2 … PR-9) sudah dibuktikan di emulator
  dan Simulator (bagian 2) dan oleh test otomatis; tidak diulang di iPhone.

| ID | Langkah | Hasil yang diharapkan | Hasil |
|---|---|---|---|
| H-0 | Di Mac: cek akun sisa dan catat sidik demo (1.3). Pastikan server menyala lewat IP Mac di hotspot (`manual_test_auth.md` bagian 4). | 0 akun ber-`id` ≥ 26; sidik tercatat. | ✅ 0 akun `id` ≥ 26, 6 akun; sidik dicatat (P.1.6 sesi Mac) |
| H-1 | iPhone masih build B.3 dan masuk ke akun demo. Buka sekali: catat jumlah langganan dan apakah Dashboard menampilkan banner "Izin notifikasi mati, jadi kamu tidak diingatkan…". Tutup. | 5 langganan demo, tanpa banner itu. | — tidak dicatat terpisah; iPhone berisi build B.3 di akun demo (status 11 Des, entri P.1.1) |
| H-2 | Pasang build P.1 **tanpa menghapus aplikasi**: `./scripts/run_device.sh --release`. Buka. | **Tetap masuk ke akun demo** tanpa pemberitahuan "Sesi berakhir" (R4); 5 langganan utuh; tanpa banner "Izin notifikasi mati…". Bila keluar sendiri: berhenti, jangan masuk lagi, laporkan. | ✅ (langkah pemilik 1) langsung Beranda akun demo, tanpa layar Masuk dan tanpa "Sesi tidak valid…", 5 langganan tampil (R4) |
| H-3 | Pengaturan iOS → Notifikasi → SubsTrack. | Izin notifikasi masih aktif. Bukti akhir pengingat tetap terjadwal: notifikasi pengingat demo **14 Des 2026 benar-benar muncul** (catat tanggal dan jamnya di bagian Hasil). | ✅ (langkah pemilik 6) izin notifikasi SubsTrack di Pengaturan iOS aktif. **Bukti akhir (notifikasi 14 Des) masih ditunggu** |
| H-4 | Tab Pengaturan. | Kartu akun paling atas: inisial "D", judul `demo@substrack.com`, subjudul "Atur profil"; lalu Sinkronisasi, Pengingat bawaan, Keluar paling bawah. Tidak ada baris Premium. | ✅ (langkah pemilik 2) kartu akun inisial "D" + `demo@substrack.com`, Sinkronisasi, Pengingat bawaan, Keluar di bawah |
| H-5 | Ketuk kartu akun → Profil. **Geser dengan jari dari tepi kiri.** | Profil: Nama "Belum diisi", Email demo, "Ubah password". Geser mengikuti jari dan kembali ke Pengaturan; tab bawah tetap terlihat. | ✅ (langkah pemilik 3) Profil dengan tab bawah tetap; geser penuh → Pengaturan |
| H-6 | Profil → Nama, ketik beberapa huruf **tanpa Simpan**, geser dari tepi kiri. | Kembali ke **Profil** (bukan Pengaturan); Nama tetap "Belum diisi"; tanpa dialog (BL-APP-1, dicatat). | ✅ (langkah pemilik 4) geser-balik → Profil, tanpa mengetik |
| H-7 | Profil → Email, **tanpa mengubah apa pun**, geser dari tepi kiri. | Kembali ke Profil; email demo tidak berubah. | ✅ (langkah pemilik 4) geser-balik → Profil |
| H-8 | Profil → Ubah password, **tanpa mengisi apa pun**, geser dari tepi kiri. | Kembali ke Profil. | ✅ (langkah pemilik 4) geser-balik → Profil; dari Profil → Pengaturan |
| H-9 | Geser setengah lalu lepas di sekitar sepertiga lebar layar (di Profil). Lalu geser dari tengah layar. | Sepertiga: tetap di Profil. Dari tengah: tidak menutup Profil. | ✅ (langkah pemilik 3) geser sedikit lalu lepas → tetap di Profil; (susulan 12 Des) geser dari tengah layar tidak menutup Profil |
| H-10 | Tab Langganan → buka satu langganan demo (detail), geser dari tepi kiri. Jangan ubah atau hapus. | Kembali ke daftar, 5 langganan utuh. | ✅ (langkah pemilik 5) detail Netflix: geser sedikit tetap terbuka, geser penuh → daftar |
| H-11 | Pindah antartab. | Tanpa animasi push (F.1 K1). | ✅ (susulan 12 Des) Langganan, Pengaturan, Beranda: langsung tanpa animasi geser |
| H-12 | Pengaturan → "Sinkronkan sekarang". | "Sinkronisasi selesai.", tanpa pemberitahuan sesi berakhir. | ✅ (langkah pemilik 2) "Sinkronisasi selesai.", tanpa pesan sesi tidak valid |
| H-13 | Tutup aplikasi lalu buka lagi. | Tetap masuk ke demo, 5 langganan. | ✅ (susulan 12 Des) ditutup dari pengalih aplikasi lalu dibuka lagi → langsung Beranda akun demo, 5 langganan |
| H-14 | Di Mac: bandingkan sidik demo dengan H-0; hapus file sidik. | Sidik SAMA (tidak ada yang berubah di server); 0 akun ber-`id` ≥ 26. | ✅ sidik demo SAMA dengan H-0; 0 akun `id` ≥ 26; file sidik dihapus |

Hasil P.1.H (12 Des 2026, oleh pemilik): iPhone 16 Pro (iOS 27.2.1), build release P.1 (HEAD
`bdc7b97`) dipasang di atas build B.3 tanpa menghapus aplikasi lewat `./scripts/run_device.sh
--release`, iPhone tersambung kabel dan Wi-Fi yang sama dengan Mac (bukan hotspot; IP Mac
10.13.254.11), backend lokal pada database `substrack`. `git diff ios/ android/` kosong
setelah build. Akun demo tidak dikeluarkan dan tidak ada yang diubah. Pemilik menjalankan enam
langkah ringkas yang dipetakan ke kolom Hasil di atas ("langkah pemilik n"), lalu tiga
langkah susulan H-9 (geser dari tengah), H-11, dan H-13 di hari yang sama. H-1 tidak dicatat
terpisah.

Catatan H-3 (keputusan pemilik, 11 Des 2026): build debug tidak dipasang di iPhone asli. Build
release tidak punya "Lihat notifikasi terjadwal" dan iOS tidak menampilkan daftar jadwal, jadi
H-3 hanya memeriksa izin; bukti akhirnya notifikasi 14 Desember. Penjadwalan ulang setiap
aplikasi dibuka (perawatan harian → `rescheduleAll`) sudah dijaga test otomatis.
