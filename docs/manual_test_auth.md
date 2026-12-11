# Uji manual akun: daftar, masuk, keluar (US-01, tugas B.2.9)

Satu putaran berurutan dari instal bersih sampai keluar, dijalankan di **emulator Android**
dan **iOS Simulator**. Setiap langkah melanjutkan keadaan langkah sebelumnya, jadi urutannya
jangan diubah. Matriks AC US-01 dan bukti otomatisnya ada di `docs/acceptance_test_mvp.md`
(bagian US-01); dokumen ini hanya berisi langkah manual (MTA-xx).

Pengujian di iPhone asli lewat hotspot ada di bagian 4 dan dijalankan terpisah oleh pemilik
project setelah tugas 7.4 ditutup.

## 1. Persiapan

### 1.1 Server `substrack-api`

1. Nyalakan MySQL dan server sesuai README `substrack-api` ("Menjalankan dari nol", langkah
   5–6):

   ```sh
   mysql.server start
   ./mvnw spring-boot:run        # dari folder substrack-api
   ```

2. Cek: `curl http://localhost:8080/actuator/health` → `{"status":"UP"...}`.
3. Aplikasi dijalankan dengan `flutter run` biasa, tanpa `--dart-define`. Alamat bawaan:
   iOS Simulator `http://localhost:8080`, emulator Android `http://10.0.2.2:8080`.
   Alamat yang tertanam terlihat di Pengaturan → alat debug → baris "Server".

### 1.2 Akun uji

Setiap platform memakai email sendiri supaya MTA-04 selalu membuat akun baru:

| Platform | Email | Password |
|---|---|---|
| Android | `uji.b29.android@substrack.test` | `rahasia1` |
| iOS Simulator | `uji.b29.ios@substrack.test` | `rahasia1` |

Kalau putaran diulang, pakai email baru (misalnya tambah angka), karena akun lama sudah ada
di server dan MTA-04 akan dijawab "Email sudah digunakan".

### 1.3 Instal bersih

| | Android (emulator) | iOS Simulator |
|---|---|---|
| Perintah | `adb uninstall com.hafizadra.subscription_tracker`, lalu `flutter run` | `xcrun simctl uninstall booted com.hafizadra.subscriptionTracker`, lalu `flutter run` |
| Alternatif | `adb shell pm clear com.hafizadra.subscription_tracker` (data, shared_prefs, dan token flutter_secure_storage ikut terhapus), lalu buka aplikasi | Tekan lama ikon → Remove App → Delete App, lalu `flutter run` |
| Yang terhapus | Database Drift, shared_preferences, token | Database Drift, shared_preferences. **Keychain tidak ikut terhapus** |

Keychain Simulator yang tidak ikut terhapus itu disengaja dan menjadi bahan uji: token lama
harus diabaikan karena penanda `auth_installed` di shared_preferences sudah hilang (MTA-01 dan
MTA-14). Reset Keychain atau `xcrun simctl erase` tidak diperlukan.

### 1.4 Menutup dan membuka aplikasi

- Android: tombol Recents → geser kartu SubsTrack ke atas, lalu buka dari ikon.
- iOS Simulator: Device → App Switcher (⇧⌘H dua kali) → geser kartu ke atas, lalu buka dari
  ikon.
- Sambungan `flutter run` terputus saat aplikasi ditutup. Itu normal; buka lagi dari ikon,
  tidak perlu `flutter run` ulang.

### 1.5 Mematikan dan menyalakan server

- Matikan: `Ctrl+C` di terminal server (MySQL tetap menyala).
- Nyalakan dengan secret sementara (MTA-11), tanpa membuka `.env`; nilai environment menang
  atas `.env`:

  ```sh
  SUBSTRACK_JWT_SECRET="$(openssl rand -base64 48)" ./mvnw spring-boot:run
  ```

- Nyalakan normal lagi: `./mvnw spring-boot:run`.

## 2. Langkah uji

| ID | AC | Langkah | Hasil yang diharapkan | Android | iOS |
|---|---|---|---|---|---|
| MTA-01 | — | Setelah instal bersih (1.3), buka aplikasi. | Indikator loading sekejap, lalu layar **Masuk** tanpa NavigationBar, tanpa pemberitahuan, tanpa pesan error. iOS: Dashboard tidak muncul walaupun Keychain masih berisi token dari putaran sebelumnya. | ✅ | ✅ |
| MTA-02 | — | Ketik email akun uji di kolom Email, lalu ketuk **"Belum punya akun? Daftar"**. | Layar **Daftar**; email yang tadi diketik sudah terisi. | ✅ | ✅ |
| MTA-03 | AC1 | (a) Kosongkan kedua kolom, ketuk **Daftar**. (b) Isi email akun uji dan password `rahasia` (7 karakter), ketuk **Daftar**. | (a) "Email wajib diisi" dan "Password wajib diisi". (b) "Password minimal 8 dan maksimal 64 karakter". Tetap di layar Daftar; tidak ada indikator kirim (tidak ada request). | ✅ | ✅ |
| MTA-04 | — | Ganti password menjadi `rahasia1`, ketuk **Daftar**. | Tombol berubah menjadi indikator dan nonaktif sesaat, lalu **Dashboard** kosong: "Rp0" dan petunjuk "Mulai dari sini: catat langganan pertamamu." | ✅ | ✅ |
| MTA-05 | — | Tab Pengaturan, gulir ke bagian **Akun**. Lalu tambah langganan **Spotify**, Rp54.990, Bulanan, tanggal tagihan bebas. | Bagian Akun: email akun uji dengan keterangan "Akun yang sedang dipakai", dan baris "Keluar". Spotify muncul di daftar. *Catatan sejak P.1.5 (11 Des 2026): judul "Akun" dan keterangan "Akun yang sedang dipakai" tidak ada lagi; email tampil di kartu akun paling atas (subjudul "Atur profil" bila nama kosong) dan "Keluar" di paling bawah (architecture.md 7.3). Hasil di kolom ini dicatat dengan tata letak lama.* | ✅ | ✅ |
| MTA-06 | — | Tutup aplikasi lalu buka lagi (1.4). | Langsung **Dashboard** tanpa layar Masuk yang berkedip; Spotify masih ada; Pengaturan → Akun masih menampilkan email yang sama. | ✅ | ✅ |
| MTA-07 | — | Pengaturan → **Keluar** → **Batal**. Lalu Keluar lagi → **Keluar**. | Dialog "Keluar dari akun?" berisi "Data langganan akan dihapus dari HP ini. Data tetap tersimpan di akunmu." (sejak B.3.6, S7), bergaya iOS di Simulator dan Material di Android. Batal: tetap masuk di Pengaturan. Keluar: dialog "Mengirim perubahan…" sekejap, lalu layar **Masuk**. Tombol kembali (Android) tidak membawa ke Dashboard. | ✅ | ✅ |
| MTA-08 | AC2 | Ketuk "Belum punya akun? Daftar". Isi email akun uji yang sama dan `rahasia1`, ketuk **Daftar**. | "Email sudah digunakan" di bawah kolom Email. Tetap di layar Daftar; email dan password tidak dihapus. | ✅ | ✅ |
| MTA-09 | AC3 | Ketuk "Sudah punya akun? Masuk". Isi password `salah1234`, ketuk **Masuk**. | "Email atau password salah". Tetap di layar Masuk; password dikosongkan, email tetap terisi. | ✅ | ✅ |
| MTA-10 | — | Isi password `rahasia1`, ketuk **Masuk**. | **Dashboard**; Spotify tampil kembali. Sejak B.3.6 (S7, menggantikan K3) Spotify dihapus dari HP saat Keluar dan yang tampil adalah hasil tarikan dari server (SY-11). | ✅ | ✅ |
| MTA-11 | — | (a) Matikan server, nyalakan dengan secret sementara (1.5). Tutup lalu buka aplikasi. (b) Matikan server, nyalakan normal. Masuk dengan `rahasia1`. | (a) Dashboard sesaat boleh tampil, lalu pindah ke layar **Masuk** dengan pemberitahuan "Sesi tidak valid atau sudah berakhir. Silakan masuk kembali." (b) **Dashboard**; Spotify masih ada; pemberitahuan tidak muncul lagi. | ✅ | ✅ |
| MTA-12 | — | (a) Matikan server. Tutup lalu buka aplikasi. (b) Tambah langganan **Netflix**, ubah biayanya, lalu hapus. (c) Pengaturan → alat debug → **Cek server**. (d) **Keluar** → Keluar; bila muncul "N perubahan belum terkirim…", pilih **Keluar dan hapus**. Lalu coba Masuk dengan `rahasia1`. (e) Nyalakan server normal, ketuk **Masuk** lagi. | (a) Langsung Dashboard, tanpa pemberitahuan sesi dan tanpa pesan error. (b) Tambah, ubah, hapus berjalan seperti biasa. (c) "Server tidak dapat dihubungi". (d) Sejak B.3.6: dialog kedua hanya muncul bila penghapusan Netflix belum sampai ke server (SY-12); setelah itu layar Masuk; pesan "Server tidak dapat dihubungi. Periksa koneksi lalu coba lagi.", isian tidak hilang, tidak crash (belum masuk + server mati = tidak bisa masuk, K2). (e) **Dashboard**; Spotify tampil kembali sebagai hasil tarikan dari server (sejak B.3.6; sebelumnya karena data lokal tidak dihapus, K3), tanpa Netflix. | ✅ | ✅ |
| MTA-13 | — | Pengaturan → **Keluar** → Keluar. Tutup lalu buka aplikasi. | Layar **Masuk** (token sudah dihapus), bukan Dashboard. | ✅ | ✅ |
| MTA-14 | — | **iOS saja.** Masuk dengan `rahasia1`. Hapus aplikasi (`xcrun simctl uninstall booted com.hafizadra.subscriptionTracker`), lalu `flutter run`. | Layar **Masuk**, bukan Dashboard: token lama di Keychain diabaikan karena penanda instal ulang hilang. Dashboard setelah masuk lagi kosong (database ikut terhapus). | — | ✅ |

Isi kolom Android dan iOS dengan ✅ (lulus), ❌ (gagal, tulis temuannya di bagian 3), atau —
(tidak berlaku).

Catatan B.3.6: kolom ✅ di atas adalah hasil putaran 9 Des 2026 dengan perilaku B.2 (K3). Sejak
B.3.6 MTA-07, MTA-10, dan MTA-12(d–e) mengikuti teks baru; uji Keluar, sesi berakhir, dan ganti
akun dengan dua perangkat dicatat di `progress.md` (B.3.6) dan nanti di
`docs/manual_test_sync.md` (B.3.7). Setelah B.3, server adalah sumber kebenaran: jangan
mengosongkan atau membuat ulang database server `substrack` setelah ada data, karena langganan
yang sudah tersinkron ikut hilang dari HP pada pull berikutnya (`architecture.md` 7.4.7).
Uji sesi berakhir tetap memakai secret JWT sementara (MTA-11), bukan menghapus akun.

## 3. Hasil

| Putaran | Platform | Tanggal | Hasil |
|---|---|---|---|
| MTA-01 – MTA-13 | Android (emulator), `uji.b29.android@substrack.test` | 9 Des 2026 | ✅ 13/13 |
| MTA-01 – MTA-14 | iOS Simulator (iPhone 16, iOS 18.6), `uji.b29.ios@substrack.test` | 9 Des 2026 | ✅ 14/14 |
| Bagian 4 (MTA-01 – MTA-13) | iPhone 16 Pro (iOS 27.2.1, hotspot, build release), `uji.b29.iphone@substrack.test` | 11 Des 2026 | ✅ 13/13 (MTA-12 (c) dilewati: alat debug tidak ada di build release) |

**Temuan:** tidak ada. Semua MTA lulus sesuai dokumen, tanpa perubahan kode.

**Catatan putaran iPhone (11 Des 2026), bukan cacat:**

- Dijalankan setelah unggah pertama ke akun presentasi (B.3.H, `manual_test_sync.md` bagian
  4). Instal bersih = hapus aplikasi dari layar utama, lalu `./scripts/run_device.sh
  --release`. Pemasangan berhasil tetapi pembukaan otomatis lewat sambungan nirkabel gagal
  ("Could not run …"); aplikasi dibuka dari ikon. MTA-01 tetap layar Masuk walaupun Keychain
  masih berisi token akun presentasi.
- MTA-11 (a): setelah sesi berakhir, kolom Email di layar Masuk kosong. Email hanya terisi
  otomatis saat berpindah antara layar Masuk dan Daftar (`AuthPrefill`).
- MTA-12 (d): dialog kedua "N perubahan belum terkirim…" tidak muncul, karena Netflix
  ditambah, diubah, dan dihapus selama server mati sehingga antrean kosong. Netflix tidak
  pernah sampai ke server.
- Izin notifikasi diminta sekali per instalasi (setelah MTA-04); masuk lagi ke akun
  presentasi di penutup tidak memintanya lagi.
- Akun uji dihapus dari server setelah putaran (`DELETE`, sisa 0, langganan yatim 0).

## 4. iPhone asli lewat hotspot (oleh pemilik, setelah 7.4 ditutup)

Tidak dijalankan agent. Persiapan jaringan (hotspot, IP Mac, firewall macOS untuk `java`, cek
dari Safari iPhone) mengikuti README `substrack-api` bagian "Akses dari iPhone (lewat
hotspot)".

1. Mac dan iPhone tersambung ke hotspot yang sama; server menyala; dari Mac,
   `curl http://$(ipconfig getifaddr en0):8080/actuator/health` → `UP`.
2. Jalankan dengan **build release**:

   ```sh
   ./scripts/run_device.sh --release
   ```

   Skrip membaca IP Mac saat dijalankan dan menempelkannya lewat `--dart-define=API_BASE_URL`.
   IP hotspot bisa berubah setiap tersambung ulang, jadi jalankan ulang skrip bila IP berubah.
3. **Kenapa release:** build debug di iPhone iOS 27 tertutup saat aplikasi pindah ke latar
   belakang (`docs/manual_test_reminders.md` bagian 1.6), sehingga langkah tutup–buka dan
   kembali dari Settings tidak bisa diuji dengan build debug. Konsekuensinya, alat debug
   Pengaturan (baris "Server" dan "Cek server") tidak tampil di build release.
4. **Izin Jaringan Lokal:** saat pertama kali terhubung, iOS menanyakan izin jaringan lokal.
   Pilih **Allow**. Bila ditolak, aplikasi hanya menampilkan "Server tidak dapat dihubungi";
   nyalakan lagi lewat Settings → Privacy & Security → Local Network → SubsTrack.
5. Jalankan MTA-01 sampai MTA-13 dengan email baru (misalnya `uji.b29.iphone@substrack.test`).
   Instal bersih: hapus aplikasi dari layar utama iPhone, lalu langkah 2. Pada MTA-12,
   langkah (c) dilewati karena alat debug tidak ada di build release.
6. Bila "Server tidak dapat dihubungi" muncul padahal server menyala: cek IP Mac (mungkin
   berubah), izin Jaringan Lokal, dan firewall macOS, lalu jalankan ulang skrip.
