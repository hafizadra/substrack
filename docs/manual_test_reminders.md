# Uji manual fitur pengingat (tugas 6.5)

Daftar uji manual untuk fitur pengingat hasil tugas 6.1–6.4b, dijalankan di iOS dan Android.
Skenario dikumpulkan dari `docs/progress.md`. Nomor skenario asli (6.2b-A1, 6.4a-3, 6.4b-5, dan
seterusnya) dipertahankan; skenario tambahan diberi nomor lanjutan pada tugas yang sama.

- **Perangkat:** iOS Simulator; emulator Android `Medium_Phone` (Android 16, API 36), terhubung
  lewat adb sebagai `emulator-5554`.
- **Build:** debug (`flutter run`). Tombol "Kirim notifikasi uji" dan "Lihat notifikasi
  terjadwal" di tab Pengaturan hanya ada di build debug.
- **Build debug di iOS 14+:** aplikasi tidak bisa dibuka dari ikonnya (juga tidak dari
  notifikasi setelah aplikasi ditutup). "Buka lagi" di iOS selalu lewat `flutter run`. Untuk
  kembali dari Settings ke aplikasi, pakai tautan "◀ SubsTrack" di pojok kiri atas
  atau app switcher, bukan ikon aplikasi.
- **Mengisi hasil:** ✅ lulus · ❌ gagal (tulis apa yang terlihat) · — tidak berlaku di
  platform itu. Temuan dicatat di [bagian 4](#4-ringkasan-hasil).
- **Aturan umum:** uji pengingat dimulai dengan **izin notifikasi menyala**, kecuali skenario
  yang memang menguji izin mati. Kalau izin mati, daftar notifikasi terjadwal di iOS kosong dan
  terlihat seperti bug.

## 1. Persiapan dan alat bantu

### 1.1 Identitas aplikasi

| | Android | iOS |
|---|---|---|
| ID | `com.hafizadra.subscription_tracker` | `com.hafizadra.subscriptionTracker` |
| Nama di pengaturan HP | SubsTrack | SubsTrack |
| Kanal notifikasi | "Pengingat tagihan" | — |

Perintah adb di dokumen ini memakai variabel berikut. Jalankan sekali di setiap terminal baru:

```sh
export ANDROID_SERIAL=emulator-5554          # adb otomatis memakai emulator ini
PKG=com.hafizadra.subscription_tracker
```

### 1.2 Membaca jadwal notifikasi

**Tombol "Lihat notifikasi terjadwal"** (Pengaturan, iOS dan Android). Dialog menampilkan
"Notifikasi terjadwal (n)", lalu ID, judul, dan isi setiap notifikasi. Waktu jadwal tidak
ditampilkan (plugin tidak memberikannya).

- ID 1 = notifikasi uji.
- ID ≥ 10 = pengingat, dengan rumus `ID = idLangganan × 10 + slot`:
  slot 0 = tagihan, 1 = trial H-2, 2 = trial H-0. Contoh: langganan id 3 → tagihan 30,
  trial 31 dan 32.
- Setelah reset (hapus aplikasi atau `pm clear`), id langganan mulai lagi dari 1.

**`dumpsys alarm` (hanya Android).** Isinya alarm yang benar-benar terdaftar di sistem. Di
Android, daftar dari tombol di atas berasal dari catatan plugin sendiri, jadi bisa tetap berisi
walaupun alarmnya sudah hilang dari sistem (misalnya setelah force-stop, skenario 6.3-2). Untuk
memastikan jadwal ada, pakai `dumpsys`.

```sh
# Semua alarm milik aplikasi, beserta beberapa baris rinciannya
adb shell dumpsys alarm | grep -A6 "$PKG"

# Ringkas: satu baris per alarm (terbukti bekerja di Android 16)
adb shell dumpsys alarm | grep -A2 "$PKG}" | grep "type="

# Jumlah alarm aplikasi (terbukti bekerja di Android 16)
adb shell dumpsys alarm | grep -A2 "$PKG}" | grep -c "type="
```

Cara membaca satu alarm:

- `RTC_WAKEUP`: alarm berdasarkan jam dinding yang membangunkan HP. Ini yang dipakai pengingat.
- `origWhen`: waktu jadwal. Di Android 16 `dumpsys` sudah menampilkannya dalam format tanggal
  dan jam, jadi tidak perlu dikonversi dengan `date -r`. Pengingat harus jatuh pukul **09.00**
  waktu setempat pada tanggal yang diharapkan.
- `window`: `0` = exact (tepat waktu); lebih dari 0 = inexact (sistem boleh menggeser waktunya
  dalam jendela itu). Di Android 16 izin exact alarm tidak diberikan otomatis, jadi pengingat
  memakai inexact (keputusan 6.1). Di emulator Android 16 jendelanya `window=+1h`: notifikasi
  bisa tampil sampai **1 jam** setelah waktu jadwal, bukan hanya beberapa menit.
- Notifikasi uji ("Kirim notifikasi uji") juga muncul di sini selama belum tampil.

**Status izin exact alarm (hanya Android):**

```sh
adb shell appops get $PKG SCHEDULE_EXACT_ALARM
# "default" atau "ignore" = tidak diizinkan → inexact; "allow" = exact
```

### 1.3 Mengembalikan aplikasi ke keadaan awal

| Tujuan | Android | iOS |
|---|---|---|
| Instal baru: data, penanda izin (`notification_permission_requested`), pengaturan, dan izin terhapus | `adb shell pm clear $PKG` (tanpa instal ulang; aplikasi ikut ditutup). Atau `adb uninstall $PKG` lalu `flutter run`. | Tekan lama ikon → Remove App → Delete App, atau `xcrun simctl uninstall booted com.hafizadra.subscriptionTracker`. Lalu `flutter run`. |
| Hanya mematikan izin notifikasi (data dan penanda tetap) | Pengaturan HP › Apps › SubsTrack › Notifications → matikan. Atau `adb shell pm revoke $PKG android.permission.POST_NOTIFICATIONS` (aplikasi ikut ditutup). | Settings › Notifications › SubsTrack › matikan Allow Notifications. |
| Mengembalikan izin ke "belum pernah ditanya" tanpa menghapus data | `adb shell pm revoke $PKG android.permission.POST_NOTIFICATIONS` lalu `adb shell pm clear-permission-flags $PKG android.permission.POST_NOTIFICATIONS user-set user-fixed`. Penanda aplikasi tetap ada, jadi dialog **tetap** tidak muncul (BR-07). | Tidak ada. `xcrun simctl privacy` tidak punya layanan notifikasi, jadi satu-satunya cara adalah hapus aplikasi. |

Karena penanda izin disimpan aplikasi, skenario yang butuh "dialog belum pernah dijawab" selalu
butuh reset penuh (baris pertama).

### 1.4 Mengubah jam (hanya untuk skenario opsional Android)

Emulator: Settings › System › Date & time → matikan "Set time automatically", lalu atur
tanggal dan jam. Setelah selesai, **nyalakan lagi** "Set time automatically".
iOS Simulator mengikuti jam Mac, jadi jam tidak diubah di iOS. Pengecekan "notifikasi
benar-benar tampil" di iOS memakai notifikasi uji (grup 6.1).

### 1.5 Data uji

Tanggal ditulis relatif terhadap hari uji: H = hari ini, H+5 = lima hari lagi. Jadwal pengingat
selalu pukul 09.00.

| Kode | Nama | Isian | Pengingat yang diharapkan |
|---|---|---|---|
| D1 | Netflix | ACTIVE, Bulanan, Rp54.990, ditagih H+10, pengingat 3 hari | Tagihan H+7 (slot 0) |
| D2 | Spotify | ACTIVE, Mingguan, Rp15.000, ditagih H+5, pengingat 3 hari | Tagihan H+2 (slot 0) |
| D3 | Canva | Free trial, mulai H, berakhir H+5, harga setelah trial Rp95.000, Bulanan | Trial H+3 (slot 1) dan H+5 (slot 2) |
| D4 | iCloud | ACTIVE, Bulanan, Rp15.000, ditagih H+10, pengingat Mati | Tidak ada |
| D5 | Gym | ACTIVE, Bulanan, Rp300.000, ditagih H+1, pengingat 3 hari | Tidak ada (H-3 sudah lewat, BR-04) |
| D6 | Duolingo | Free trial, mulai H, berakhir H+1, harga setelah trial Rp60.000, Bulanan | Hanya trial H+1 (slot 2); H-2 sudah lewat |

### 1.6 Persiapan iPhone asli (tugas 7.4)

Perangkat yang dipakai: iPhone 16 Pro, iOS 27.2.1, dengan Xcode 27.2 dan Flutter 3.47.9. Untuk
iOS 27, Xcode 26.0.1 tidak cukup, jadi Xcode harus di-update dulu.

- **Signing tanpa Team ID di repo.** Signing pertama dilakukan di Xcode (target Runner ›
  Signing & Capabilities › Personal Team). Xcode lalu menulis `DEVELOPMENT_TEAM` dan menaikkan
  `objectVersion` 54 → 60 di `project.pbxproj`. Sesudah sertifikat dibuat, tutup Xcode lalu
  `git restore ios/Runner.xcodeproj/project.pbxproj`. `flutter run` tetap bisa menandatangani
  karena Flutter mengambil Team dari sertifikat di Keychain, lalu menyerahkannya ke `xcodebuild`.
  Hook lokal `.git/hooks/pre-commit` menolak commit berisi `DEVELOPMENT_TEAM = <Team ID>`. Sebelum
  commit, `git diff ios/` harus kosong.
- **Developer Mode dan Trust.** Settings › Privacy & Security › Developer Mode (iPhone restart).
  Setelah pemasangan pertama: Settings › General › VPN & Device Management › Apple Development ›
  Trust. Trust bisa hilang bila aplikasi dihapus dan itu satu-satunya aplikasi dari developer
  yang sama. Akun gratis: profile berlaku 7 hari.
- **Masalah: `flutter run` tidak tersambung ke aplikasi (8 Des 2026).**
  - Gejala: aplikasi terbuka normal di iPhone, tetapi `flutter run` berulang kali menulis
    `SocketException: Connection refused ... address = 127.0.0.1, port = <port>`. Tidak ada
    proses `iproxy` yang berjalan, dan `iproxy` yang dijalankan langsung berhenti dengan
    **exit 137** (dimatikan sistem). macOS juga menampilkan dialog "“iproxy” Not Opened" (dipilih Done).
  - Penyebab: alat iOS milik Flutter (`iproxy` dan library-nya) di cache Flutter dari Homebrew
    punya atribut `com.apple.quarantine`. File itu ditandatangani FLUTTER.IO LLC tetapi tidak
    dinotarisasi, jadi Gatekeeper menolak menjalankannya (`spctl`: "Unnotarized Developer ID").
    `iproxy` meneruskan port VM Service dari iPhone ke Mac. Tanpa `iproxy`, `flutter run` tidak
    bisa tersambung. Simulator dan emulator tidak memakai `iproxy`, jadi masalah ini baru muncul
    di iPhone asli. Izin Local Network bukan penyebabnya.
  - Perbaikan: cabut karantina hanya di folder alat iOS Flutter (tanda tangan tetap utuh,
    `codesign --verify --strict` OK):

    ```sh
    cd /opt/homebrew/share/flutter/bin/cache/artifacts
    xattr -dr com.apple.quarantine libusbmuxd libimobiledevice libimobiledeviceglue libplist openssl ios-deploy
    ```

    Cek: `iproxy --version` harus keluar normal bila dijalankan dengan `DYLD_LIBRARY_PATH`
    seperti saat dipakai Flutter. Tanpa variabel itu, yang muncul error `dyld` dan bukan exit 137.
  - Perlu diulang setelah upgrade Flutter atau `flutter precache`, karena artefak yang diunduh
    ulang bisa dikarantina lagi.
- **Build debug tertutup saat pindah ke latar belakang (iPhone asli, iOS 27).** Setiap kali
  aplikasi debug meninggalkan layar (membuka Settings lewat "Buka pengaturan" atau kembali ke
  layar beranda HP), log `flutter run` menulis `sandbox_extension_issue_file failed ...`, lalu
  "Lost connection to device.", dan proses aplikasi berakhir. Akibatnya:
  - "◀ SubsTrack" dan app switcher tidak bisa membawa kembali aplikasi debug. Langkah sesudah
    Settings dimulai dengan `flutter run` ulang. Data dan izin tetap ada.
  - Notifikasi uji dicek dengan tetap di dalam aplikasi, karena notifikasi tampil walaupun
    aplikasi di depan (6.1-1).
  - Refresh status izin saat kembali dari Settings (BR-07, 6.4a-4, dan 6.4a-5) tidak bisa
    diuji dengan build debug. Uji itu dilakukan dengan build release.
  - Simulator tidak mengalami ini. Di sana aplikasi debug tetap hidup di latar belakang.
  - Untuk demo di iPhone (Tahap 2) pakai build release: `./scripts/run_device.sh --release`
    (script dibuat di B.2.1). Build release tidak mendukung hot reload, tetapi tetap hidup
    saat aplikasi pindah ke latar belakang.
- **Trust hilang setelah aplikasi dihapus.** Setelah SubsTrack dihapus lalu dipasang ulang,
  pemasangan tertahan di "Installing and launching" sampai developer di-Trust ulang.

## 2. Urutan putaran

Skenario 6.2b-A, 6.2b-B (digabung dengan 6.4a), dan 6.2b-C masing-masing harus mulai dari instal
baru, jadi minimal ada dua reset. Semua uji lain dikerjakan di sela-selanya tanpa reset.

| Putaran | Keadaan awal | Grup yang dikerjakan | Reset sebelum mulai |
|---|---|---|---|
| 1 | Instal baru, dialog izin belum pernah tampil | [3.1](#31-izin-pertama-kali-diberikan-62b-skenario-a) 6.2b-A | Instal baru |
| 2 | Lanjut dari putaran 1, izin menyala | [3.2](#32-penjadwalan-saat-data-berubah-62a) 6.2a → [3.3](#33-pengingat-bawaan-64b) 6.4b → [3.4](#34-jadwal-ulang-saat-aplikasi-dibuka-63) 6.3 → [3.5](#35-notifikasi-tampil-61) 6.1 | Tidak ada |
| 3 | Instal baru | [3.6](#36-izin-ditolak-dan-banner-62b-skenario-b--64a) 6.2b-B + 6.4a | Reset ke-1 |
| 4 | Instal baru | [3.7](#37-tombol-debug-lebih-dulu-62b-skenario-c) 6.2b-C | Reset ke-2 |
| 5 | Instal baru, hanya Android | [3.8](#38-izin-diberikan-lewat-pengaturan-hp-hanya-android) | Reset ke-3 (`pm clear`, tanpa instal ulang) |
| 6 | Opsional | [3.9](#39-opsional) | Sesuai skenario |

Total: iOS menghapus aplikasi 2 kali; Android menjalankan `pm clear` 3 kali tanpa instal ulang.

## 3. Skenario

Kolom **Kondisi awal**: *Instal* = baru atau lanjut; *Izin* = belum ditanya, menyala, atau
ditolak. "Lanjut" berarti meneruskan keadaan dari baris sebelumnya.

### 3.1 Izin pertama kali diberikan (6.2b skenario A)

Putaran 1. Mulai dari instal baru.

| ID | Kondisi awal | Langkah | Hasil yang diharapkan | BR | iOS | Android |
|---|---|---|---|---|---|---|
| 6.2b-A0 | Instal baru; izin belum ditanya | Buka aplikasi, lihat Beranda dan Pengaturan. | Tidak ada dialog izin saat aplikasi dibuka. Tidak ada banner. | BR-07 | ✅ | ✅ |
| 6.2b-A1 | Lanjut | Tambah D4 (iCloud, pengingat Mati), Simpan. | Dialog izin **tidak** muncul. Form tertutup, iCloud ada di daftar. Banner tidak muncul. | BR-07 | ✅ | ✅ |
| 6.2b-A2 | Lanjut | Tambah D1 (Netflix, 3 hari), Simpan. Saat dialog muncul, pilih **Allow**. | Dialog muncul **sebelum** form tertutup. Setelah Allow, form tertutup normal dan Netflix tersimpan sesuai isian. | BR-07 | ✅ | ✅ |
| 6.2b-A3 | Lanjut; izin menyala | Pengaturan › "Lihat notifikasi terjadwal". Android: juga `dumpsys alarm` (1.2). | Ada 1 entri ID `idNetflix×10+0`, judul "Tagihan Netflix 3 hari lagi", tanpa menyimpan ulang. Android: satu alarm pada H+7 pukul 09.00. | BR-07, BR-04 | ✅ | ✅ |
| 6.2b-A4 | Lanjut | Tambah D2 (Spotify, 3 hari), Simpan. | Dialog **tidak** muncul lagi. Entri Spotify bertambah di daftar terjadwal. | BR-07 | ✅ | ✅ |
| 6.2b-A5 | Lanjut | Buka tab Beranda. | Banner "Pengingat tidak aktif" **tidak** tampil. Kalau tampil, dialog izin tidak memicu `onResume` dan status izin tidak diperbarui (pertanyaan terbuka dari 6.4a, terutama di Android). | BR-07, US-04 AC5 | ✅ | ✅ |

### 3.2 Penjadwalan saat data berubah (6.2a)

Putaran 2. Lanjut dari 3.1: izin menyala, data D1, D2, D4 sudah ada. Setelah setiap langkah,
cek "Lihat notifikasi terjadwal"; di Android cek juga `dumpsys alarm`.

| ID | Kondisi awal | Langkah | Hasil yang diharapkan | BR | iOS | Android |
|---|---|---|---|---|---|---|
| 6.2a-1 | Lanjut; izin menyala | Buka entri Netflix di daftar terjadwal. | Judul "Tagihan Netflix 3 hari lagi"; isi "Rp54.990 akan ditagih pada <tanggal H+10>." (format tanggal seperti "12 Des 2026"). | BR-04 | — dilewati: logika Dart lintas platform, sudah lulus di Android dan dijaga unit test | ✅ |
| 6.2a-2 | Lanjut | Ubah Netflix: pengingat → 1 hari, Simpan. | ID entri **sama**, judul berubah menjadi "Tagihan Netflix besok". Jumlah entri tidak bertambah. Android: tetap satu alarm Netflix, kini H+9 pukul 09.00. | BR-05 | ✅ | ✅ |
| 6.2a-3 | Lanjut | Ubah Netflix: pengingat → Mati, Simpan. | Entri Netflix hilang. Android: alarm Netflix hilang. | BR-04, BR-05 | ✅ | ✅ |
| 6.2a-4 | Lanjut | Ubah Netflix: pengingat → 3 hari lagi, Simpan. | Entri Netflix kembali dengan ID yang sama (persiapan grup berikut). | BR-05 | ✅ | ✅ |
| 6.2a-5 | Lanjut | Tambah langganan, pilih Siklus = Mingguan, buka pilihan Pengingat. Batalkan tanpa menyimpan. | Hanya ada 1 hari, 3 hari, dan Mati (tidak ada 7). Teks bantuan "Siklus mingguan: paling lama 3 hari sebelum". | BR-04 | — dilewati: logika Dart lintas platform, sudah lulus di Android dan dijaga unit test | ✅ |
| 6.2a-6 | Lanjut | Tambah D5 (Gym, ditagih H+1, 3 hari), Simpan. | Tersimpan tanpa error, tetapi **tidak ada** entri Gym karena H-3 sudah lewat. | BR-04 | — dilewati: logika Dart lintas platform, sudah lulus di Android dan dijaga unit test | ✅ |
| 6.2a-7 | Lanjut | Tambah D3 (trial Canva), Simpan. | Form tidak menampilkan pilihan Pengingat, hanya catatan pengingat trial. Ada 2 entri: slot 1 "Trial Canva berakhir 2 hari lagi" (isi "Mulai <tanggal H+5> ditagih Rp95.000 / bulan. Batalkan sebelum itu bila tidak ingin lanjut.") dan slot 2 "Trial Canva berakhir hari ini" (isi "Batalkan hari ini bila tidak ingin ditagih Rp95.000 / bulan."). Android: alarm H+3 dan H+5 pukul 09.00. | BR-06 | ✅ | ✅ |
| 6.2a-8 | Lanjut | Tambah D6 (trial Duolingo, berakhir H+1), Simpan. | Hanya entri slot 2 "Trial Duolingo berakhir hari ini"; slot 1 tidak ada karena sudah lewat. | BR-04, BR-06 | ✅ | ✅ |
| 6.2a-9 | Lanjut | Buka detail Duolingo › "Saya sudah membatalkan trial ini" › konfirmasi. | Snackbar "Trial ditandai sudah dibatalkan". Status menjadi Dibatalkan; entri Duolingo hilang. | BR-06, BR-09 | ✅ | ✅ |
| 6.2a-10 | Lanjut | Buka detail Gym › hapus › konfirmasi "Hapus langganan?". Lalu hapus juga Spotify. | Gym dan Spotify hilang dari daftar. Entri Spotify hilang dari daftar terjadwal; Android: alarm Spotify hilang. | BR-10 | ✅ | ✅ |

Data yang tersisa untuk grup berikut: Netflix (3 hari), iCloud (Mati), Canva (trial).

### 3.3 Pengingat bawaan (6.4b)

Putaran 2, lanjut. Izin menyala. Sebelum mulai, catat isi "Lihat notifikasi terjadwal" (dipakai
di 6.4b-8).

| ID | Kondisi awal | Langkah | Hasil yang diharapkan | BR | iOS | Android |
|---|---|---|---|---|---|---|
| 6.4b-1 | Lanjut; pengaturan belum pernah diubah | Buka Pengaturan. | Bagian "Pengingat bawaan" dengan teks "Untuk langganan baru, pukul 09.00. Siklus mingguan paling lama 3 hari sebelum." dan segmen 1 hari / 3 hari / 7 hari / Mati; **3 hari** terpilih. iOS: segmen bergaya iOS; Android: segmented button Material. | BR-04 | ✅ | ✅ |
| 6.4b-2 | Lanjut | Pilih **7 hari**. Buka form Tambah langganan. | Pengingat di form menampilkan "7 hari sebelum". | BR-04 | — dilewati: logika Dart lintas platform, sudah lulus di Android dan dijaga unit test | ✅ |
| 6.4b-3 | Lanjut (form terbuka, belum memilih pengingat) | Ganti Siklus ke Mingguan, lalu kembali ke Bulanan. | Mingguan: pengingat menjadi "3 hari sebelum" dengan teks bantuan, tanpa pesan error. Bulanan: kembali "7 hari sebelum". | BR-04 | — dilewati: logika Dart lintas platform, sudah lulus di Android dan dijaga unit test | ✅ |
| 6.4b-4 | Lanjut | Pilih pengingat "1 hari sebelum", lalu ganti ke Mingguan dan kembali ke Bulanan. Batalkan form. | Tetap "1 hari sebelum" di kedua siklus. | BR-04 | — dilewati: logika Dart lintas platform, sudah lulus di Android dan dijaga unit test | ✅ |
| 6.4b-5 | Lanjut | Buka Netflix › Ubah. | Pengingat menampilkan "3 hari sebelum" (nilai Netflix), bukan bawaan 7. Batalkan tanpa menyimpan. | BR-04 | — dilewati: logika Dart lintas platform, sudah lulus di Android dan dijaga unit test | ✅ |
| 6.4b-6 | Lanjut; bawaan masih 7 | Tambah trial baru "YouTube Premium", Siklus Mingguan, mulai H, berakhir H+5, Rp59.000, Simpan. | Catatan pengingat di form menyebut "3 hari sebelum" (7 disesuaikan ke mingguan). Setelah simpan: entri slot 1 (H+3) dan slot 2 (H+5) terjadwal. | BR-06, BR-04 | — dilewati: logika Dart lintas platform, sudah lulus di Android dan dijaga unit test | ✅ |
| 6.4b-7 | Lanjut | Pengaturan › pilih **Mati**. Tutup aplikasi (geser dari app switcher/recents), buka lagi (iOS: lewat `flutter run`). Buka form Tambah langganan. | Di Pengaturan, Mati masih terpilih. Form baru menampilkan pengingat "Mati". | BR-04 | ✅ | ✅ |
| 6.4b-8 | Lanjut | Bandingkan "Lihat notifikasi terjadwal" dengan catatan sebelum 6.4b-1. | Entri Netflix dan Canva tidak berubah (ID dan teks sama); yang bertambah hanya YouTube Premium. Mengganti pengaturan tidak menjadwalkan ulang apa pun. | BR-04 | — dilewati: logika Dart lintas platform, sudah lulus di Android dan dijaga unit test | ✅ |

Setelah grup ini, kembalikan Pengingat bawaan ke **3 hari** supaya tidak mengganggu grup berikut.

### 3.4 Jadwal ulang saat aplikasi dibuka (6.3)

Putaran 2, lanjut. Izin menyala. Data: Netflix, iCloud, Canva, YouTube Premium.

| ID | Kondisi awal | Langkah | Hasil yang diharapkan | BR | iOS | Android |
|---|---|---|---|---|---|---|
| 6.3-1 | Lanjut; izin menyala | Catat daftar terjadwal (dan jumlah alarm di Android). Tutup aplikasi lewat app switcher/recents, buka lagi (iOS: lewat `flutter run`), cek lagi. | Isi dan jumlah sama persis; tidak ada entri ganda. Form simpan tetap tertutup tanpa jeda. | BR-05, BR-11 | ✅ | ✅ |
| 6.3-2 | Lanjut | **Hanya Android.** `adb shell am force-stop $PKG`, lalu hitung alarm (1.2). Buka aplikasi lagi, tunggu Beranda tampil, hitung lagi. | Setelah force-stop: alarm aplikasi 0 (Android menghapus alarm aplikasi yang dihentikan paksa; daftar dari tombol aplikasi bisa tetap berisi, lihat 1.2). Setelah dibuka: jumlah alarm kembali seperti di 6.3-1. | BR-11 | — | ✅ Setelah force-stop 0 alarm; setelah dibuka 5. |
| 6.3-3 | Lanjut | **Hanya Android.** `adb reboot`, lalu `adb wait-for-device` dan tunggu `adb shell getprop sys.boot_completed` bernilai `1`. **Jangan** buka aplikasi. Hitung alarm (beri jeda ±1 menit setelah boot). | Jumlah alarm sama seperti sebelum reboot (receiver boot plugin menjadwalkan ulang tanpa membuka aplikasi). | NFR-03 | — | ✅ 5 alarm setelah reboot, tanpa membuka aplikasi. |

### 3.5 Notifikasi tampil (6.1)

Putaran 2, lanjut. Izin menyala. Notifikasi uji dijadwalkan sekitar 1 menit lagi. Di Android
jadwalnya inexact dengan jendela sampai 1 jam (`window=+1h`, lihat 1.2), jadi bisa terlambat
sampai 1 jam; tunggu sampai 1 jam sebelum menandai gagal.

| ID | Kondisi awal | Langkah | Hasil yang diharapkan | BR | iOS | Android |
|---|---|---|---|---|---|---|
| 6.1-1 | Lanjut; izin menyala | Pengaturan › "Kirim notifikasi uji". Tetap di aplikasi. | Snackbar "Notifikasi uji dijadwalkan. Keluar dari aplikasi dan tunggu." Tidak ada dialog izin. Notifikasi tetap tampil walaupun aplikasi di depan. | BR-07 | ✅ | ✅ |
| 6.1-2 | Lanjut | Kirim notifikasi uji, lalu kembali ke layar beranda HP. | Notifikasi tampil. | — | ✅ | ✅ |
| 6.1-3 | Lanjut | Kirim notifikasi uji, lalu tutup aplikasi dari app switcher/recents (bukan force-stop). | Notifikasi tampil walaupun aplikasi ditutup. | NFR-03 | ✅ | ✅ |
| 6.1-4 | Lanjut | Ketuk notifikasi yang tampil. iOS: ketuk saat aplikasi masih di latar belakang (seperti 6.1-2), karena build debug yang sudah ditutup tidak bisa dibuka dari notifikasi. | Aplikasi terbuka tanpa crash. | — | ✅ Diuji dengan mengetuk notifikasi saat aplikasi di latar belakang, bukan setelah ditutup. iPhone asli, build release (7.4 putaran 8, B6): ✅ dari keadaan tertutup. | ✅ |
| 6.1-5 | Lanjut | **Hanya Android.** Lihat ikon notifikasi di status bar dan laci notifikasi. Buka Pengaturan HP › Apps › SubsTrack › Notifications. | Ikon terlihat jelas (bukan kotak putih polos). Ada kanal "Pengingat tagihan". | — | — | ✅ |
| 6.1-6 | Lanjut | **Hanya Android.** `adb shell appops get $PKG SCHEDULE_EXACT_ALARM` dan lihat `window` alarm Netflix di `dumpsys alarm`. | Izin exact tidak diberikan (`default`/`ignore`), dan `window` lebih dari 0 (inexact). Ini sesuai keputusan 6.1, bukan bug. | BR-07 | — | ✅ appops: `Default mode: default`. |

### 3.6 Izin ditolak dan banner (6.2b skenario B + 6.4a)

Putaran 3. **Reset ke-1** (1.3 baris pertama). Langkah 6.4a-2 sekaligus menjadi 6.2b-B1, dan
6.4a-4 sekaligus menjadi 6.2b-B4.

| ID | Kondisi awal | Langkah | Hasil yang diharapkan | BR | iOS | Android |
|---|---|---|---|---|---|---|
| 6.4a-1 | — | Hapus aplikasi (Android: boleh `pm clear`), lalu `flutter run`. | Aplikasi terbuka kosong, tanpa dialog izin. | BR-07 | ✅ | ✅ |
| 6.4a-2 = 6.2b-B1 | Instal baru; izin belum ditanya | Tambah trial (pakai D3, Canva), Simpan. Pilih **Don't Allow**. | Form tertutup, Canva tetap tersimpan. Beranda menampilkan banner "Pengingat tidak aktif" paling atas, tanpa tombol tutup. iOS: daftar terjadwal kosong. Android: catat apa yang terlihat di daftar dan `dumpsys alarm` (Android bisa tetap menyimpan alarm walau izin mati; notifikasinya saja yang tidak tampil). | BR-07, US-04 AC5 | ✅ Daftar terjadwal kosong setelah izin ditolak (berbeda dengan Android yang tetap menyimpan alarm). | ✅ Daftar terjadwal berisi ID 11 dan 12; `dumpsys` berisi 2 alarm (Android tetap menyimpan alarm walau izin mati, berbeda dengan iOS). |
| 6.2b-B2 | Lanjut; izin ditolak | Tambah D1 (Netflix, 3 hari), Simpan. Lalu ubah Netflix (misalnya biaya), Simpan. | Dialog **tidak** muncul di kedua simpan, termasuk di Android 13+ yang sebenarnya bisa menampilkan dialog lagi. Data tersimpan. | BR-07 | ✅ | ✅ |
| 6.2b-B3 | Lanjut | Pengaturan › "Kirim notifikasi uji". | Tidak ada dialog. Snackbar "Izin notifikasi ditolak. Aktifkan di Pengaturan HP." | BR-07 | ✅ | ✅ |
| 6.4a-3 | Lanjut | Beranda › banner › "Buka pengaturan". | Pengaturan HP terbuka di halaman notifikasi aplikasi (iOS: Settings › SubsTrack; Android: halaman Notifications aplikasi; halaman info aplikasi hanya cadangan bila halaman notifikasi tidak bisa dibuka). Dialog izin tidak muncul. | BR-07 | Simulator: ❌ Halaman yang terbuka tidak konsisten: kadang halaman Notifications aplikasi, kadang halaman utama Settings. Lihat bagian 4. iPhone asli (7.4, 8 Des 2026): ✅ 4 dari 4 ketukan membuka halaman Notifications SubsTrack. | ✅ Membuka halaman Notifications aplikasi (bukan App info). |
| 6.4a-4 = 6.2b-B4 | Lanjut (di pengaturan HP) | Nyalakan izin notifikasi, kembali ke aplikasi (tanpa menutupnya; iOS: lewat "◀ SubsTrack" atau app switcher). Cek daftar terjadwal. Lalu Pengaturan › "Kirim notifikasi uji". | Banner hilang sendiri. Daftar terjadwal terisi (Canva slot 1 dan 2, Netflix slot 0) tanpa simpan ulang dan tanpa entri ganda. Notifikasi uji berhasil (snackbar "dijadwalkan", notifikasi tampil) tanpa dialog. | BR-07, BR-11 | ✅ | ✅ 3 alarm setelah izin dinyalakan. |
| 6.4a-5 | Lanjut; izin menyala | Matikan lagi izin di pengaturan HP, kembali ke aplikasi (iOS: lewat "◀ SubsTrack" atau app switcher). Android: matikan lewat halaman Notifications (cara `pm revoke` menutup aplikasi). | Banner "Pengingat tidak aktif" muncul lagi. | BR-07, US-04 AC5 | ✅ | ✅ |
| 6.4a-6 | Lanjut; izin ditolak | Hapus Canva dan ubah Netflix menjadi pengingat Mati (atau hapus juga), sehingga hanya tersisa langganan dengan pengingat Mati. | Banner hilang walaupun izin tetap mati. | BR-07, US-04 AC5 | ✅ | ✅ |

### 3.7 Tombol debug lebih dulu (6.2b skenario C)

Putaran 4. **Reset ke-2.**

| ID | Kondisi awal | Langkah | Hasil yang diharapkan | BR | iOS | Android |
|---|---|---|---|---|---|---|
| 6.2b-C1 | Instal baru; izin belum ditanya | Sebelum menyimpan apa pun: Pengaturan › "Kirim notifikasi uji". Pilih **Don't Allow**. | Dialog izin muncul. Setelah ditolak: snackbar "Izin notifikasi ditolak. Aktifkan di Pengaturan HP." | BR-07 | ✅ | ✅ |
| 6.2b-C2 | Lanjut; izin ditolak | Tambah D1 (Netflix, 3 hari), Simpan. | Dialog **tidak** muncul (penanda sudah ditulis oleh tombol debug). Netflix tersimpan; banner muncul di Beranda. | BR-07 | ✅ | ✅ |

### 3.8 Izin diberikan lewat pengaturan HP (hanya Android)

Putaran 5. **Reset ke-3:** `adb shell pm clear $PKG`. Skenario ini tidak bisa di iOS karena
aplikasi baru muncul di Settings iOS setelah pernah meminta izin.

| ID | Kondisi awal | Langkah | Hasil yang diharapkan | BR | iOS | Android |
|---|---|---|---|---|---|---|
| 6.2b-D1 | Instal baru; izin belum ditanya | Buka aplikasi. Sebelum menyimpan apa pun, buka Pengaturan HP › Apps › SubsTrack › Notifications, nyalakan, kembali ke aplikasi. | Aplikasi tetap normal; tidak ada banner. | BR-07 | — | ✅ |
| 6.2b-D2 | Lanjut; izin menyala, penanda belum ada | Tambah D1 (Netflix, 3 hari), Simpan. | Dialog **tidak** muncul karena izin sudah diberikan. Entri Netflix langsung terjadwal. | BR-07 | — | ✅ |

### 3.9 Opsional

Dikerjakan bila ada waktu. Hasilnya tetap dicatat, tetapi tidak menghalangi 6.5 selesai.

**Android 12 ke bawah** (butuh AVD baru, misalnya API 32; tidak ada dialog `POST_NOTIFICATIONS`).

| ID | Kondisi awal | Langkah | Hasil yang diharapkan | BR | iOS | Android ≤12 |
|---|---|---|---|---|---|---|
| OPS-1 | Instal baru di AVD API 32 | Tambah D1 (Netflix, 3 hari), Simpan. | Tidak ada dialog izin (notifikasi otomatis diizinkan). Entri Netflix terjadwal. | BR-07 | — | |
| OPS-2 | Lanjut | `adb shell appops get $PKG SCHEDULE_EXACT_ALARM` dan lihat `window` alarm Netflix. | Exact diizinkan otomatis di Android 12; `window` 0. | BR-07 | — | |
| OPS-3 | Lanjut | Matikan notifikasi aplikasi di Pengaturan HP, kembali ke aplikasi. | Banner "Pengingat tidak aktif" muncul. | US-04 AC5 | — | |
| OPS-4 | Lanjut | Ketuk "Buka pengaturan". Catat apakah pengaturan HP langsung terbuka, atau baru terbuka di ketukan kedua. Kalau muncul snackbar, catat teksnya. | Pengaturan notifikasi aplikasi terbuka. Perilaku persisnya belum pernah diuji (catatan 6.4a), jadi catat yang terlihat. | BR-07 | — | |

**Android 16, mengubah jam emulator** (1.4). Kembalikan "Set time automatically" setelah selesai.

| ID | Kondisi awal | Langkah | Hasil yang diharapkan | BR | iOS | Android |
|---|---|---|---|---|---|---|
| OPS-5 | Izin menyala | Atur jam emulator ke pukul 08.55 hari ini. Tambah langganan ACTIVE Bulanan ditagih H+3 dengan pengingat 3 hari. Tutup aplikasi, tunggu. | Notifikasi "Tagihan <nama> 3 hari lagi" tampil sekitar pukul 09.00 (inexact, bisa terlambat sampai 1 jam). | BR-04, US-04 | — | Dijalankan sebagai AT-14 (opsional) di `docs/acceptance_test_mvp.md`; hasil dicatat di sana. |
| OPS-6 | Ada trial (misalnya D3, berakhir H+5) dengan izin menyala | Atur tanggal emulator ke H+6. Buka aplikasi. | Trial menjadi ACTIVE dengan harga setelah trial; entri trial (slot 1 dan 2) hilang, entri tagihan (slot 0) muncul sesuai pengingat yang tersimpan, pada tagihan berikutnya setelah roll-forward. | BR-06, BR-03, BR-05 | — | Dijalankan sebagai AT-13 di `docs/acceptance_test_mvp.md`; hasil dicatat di sana. |

### 3.10 Di luar cakupan uji manual

- **Batas 64 notifikasi (BR-11):** butuh puluhan langganan; sudah diuji di unit test 6.3
  (`subscription_maintenance_service_test.dart`, kasus 70 → 64).
- **Status PAUSED:** belum ada aksi jeda di UI; pembatalan pengingat untuk status tidak aktif
  diuji di unit test planner dan repository.
- **Race simpan vs jadwal ulang:** diuji dengan antrean dan gate di unit test 6.3.
- **Zona waktu diganti saat aplikasi berjalan:** keterbatasan yang sudah diketahui (catatan 6.1);
  `tz.local` baru diperbarui setelah aplikasi dibuka ulang.

## 4. Ringkasan hasil

| Putaran | iOS (tanggal, hasil) | Android (tanggal, hasil) |
|---|---|---|
| 1 — 6.2b-A | 19 Nov 2026, ✅ 6/6 | 18 Nov 2026, ✅ 6/6 |
| 2 — 6.2a, 6.4b, 6.3, 6.1 | 19 Nov 2026 (versi ringkas), ✅ 14/23, 9 dilewati | 18 Nov 2026, ✅ 27/27 |
| 3 — 6.2b-B + 6.4a | 19 Nov 2026, ✅ 7/8, ❌ 6.4a-3 | 18 Nov 2026, ✅ 8/8 |
| 4 — 6.2b-C | 19 Nov 2026, ✅ 2/2 | 18 Nov 2026, ✅ 2/2 |
| 5 — izin dari pengaturan HP | — | 18 Nov 2026, ✅ 2/2 |
| 6 — opsional | — | Belum dikerjakan |
| 7 — iPhone asli, 7.4 Putaran A | 8 Des 2026, iPhone 16 Pro iOS 27.2.1, debug: ✅ 7/7 (A1–A7), A8 dilewati | — |

Tanggal relatif (1.5): Android memakai H = 18 Nov 2026, iOS memakai H = 19 Nov 2026.

**Temuan** (ID skenario, platform, yang terlihat, tindak lanjut):

- **6.1-6 / 3.5, Android:** alarm inexact memakai jendela sampai 1 jam (`dumpsys`:
  `window=+1h`), bukan "beberapa menit" seperti tertulis sebelumnya. Teks di 1.2, 3.5, dan
  OPS-5 sudah diseragamkan menjadi "sampai 1 jam".
- **6.2a-7, iOS dan Android:** hasil yang diharapkan kurang tanggal. Isi asli notifikasi slot 1:
  "Mulai 23 Nov 2026 ditagih Rp95.000 / bulan. Batalkan sebelum itu bila tidak ingin lanjut."
  (H = 18 Nov 2026, jadi tanggalnya H+5). Teks di 6.2a-7 sudah diperbaiki menjadi
  `<tanggal H+5>`.
- **1.2, Android 16:** perintah hitung alarm lama tidak dipakai lagi; diganti perintah ringkas
  yang terbukti bekerja (`grep -A2 "$PKG}" | grep "type="` dan `grep -c "type="`). `dumpsys`
  sudah menampilkan `origWhen` dalam format tanggal, jadi `date -r` tidak perlu.
- **Di luar fitur pengingat, Android:** nama aplikasi masih "subscription_tracker" dan ikon
  aplikasi masih logo Flutter bawaan. Dicatat untuk dirapikan sebelum rilis. Tindak lanjut:
  tugas 7.2 (selesai: nama "SubsTrack", ikon baru).
- **6.4a-3, iOS Simulator: ❌.** Tombol "Buka pengaturan" di banner tidak selalu membuka
  halaman yang sama. Pengamatan apa adanya:
  - 17 Nov 2026 (uji 6.4a): membuka halaman Notifications aplikasi.
  - 19 Nov 2026, putaran 3 (setelah instal ulang): membuka halaman utama Settings.
  - 19 Nov 2026, sesudah putaran 4, tanpa instal ulang: membuka halaman Notifications
    aplikasi.
  - Setelah instal ulang berikutnya: halaman utama Settings, baik pada ketukan pertama maupun
    kedua, juga setelah aplikasi Settings ditutup dari app switcher; juga ketika Settings sudah
    ditutup sebelum instal ulang.

  Perilakunya tidak konsisten. Tindak lanjut: tugas 6.6 (a) penyelidikan, (b) petunjuk di
  banner.

  **Hasil penyelidikan 6.6 (a)** (19 Nov 2026, simulator iPhone 16e iOS 26.0.1, Xcode 26.0.1):

  - **Kode plugin** (`flutter_local_notifications` 23.0.2,
    `ios/.../FlutterLocalNotificationsPlugin.m`, `openAppNotificationSettings:`): di iOS 15.4+
    dipakai `UIApplicationOpenNotificationSettingsURLString`; jalur cadangan
    `UIApplicationOpenSettingsURLString` (halaman aplikasi di Settings) hanya dipakai bila
    `openURL` melapor gagal, atau di iOS di bawah 15.4:

    ```objc
    if (@available(iOS 15.4, *)) {
      NSURL *notificationSettingsUrl =
          [NSURL URLWithString:UIApplicationOpenNotificationSettingsURLString];
      if (notificationSettingsUrl != nil) {
        [application openURL:notificationSettingsUrl
            options:@{}
            completionHandler:^(BOOL success) {
              if (success) {
                result(@(YES));
              } else {
                openAppSettings();
              }
            }];
        return;
      }
    }
    ```

    Komentar plugin sendiri: *"even on supported versions, the destination screen may vary by
    OS/device configuration."*
  - **`openURL` tetap melapor berhasil.** Nilai `success` hanya berarti aplikasi Settings
    terbuka, bukan halaman yang benar. Jadi saat yang tampil halaman utama, plugin tetap
    mengembalikan `true`, jalur cadangan tidak jalan, dan aplikasi tidak bisa mendeteksinya
    (snackbar `settingsUnavailable` tidak muncul).
  - **Dokumentasi Apple:** URL ini membuka pengaturan notifikasi aplikasi *"if it has any"*.
    Apple tidak menjelaskan apa yang terjadi bila halaman itu belum ada, dan tidak menyebut
    perbedaan di Simulator.
  - **Laporan forum** (developer, bukan Apple): URL Settings kadang membuka halaman utama,
    juga di HP sungguhan (iOS 12 dan seterusnya); dugaan mereka, aplikasi yang baru dipasang
    belum terdaftar di daftar Settings. Ada juga laporan halaman aplikasi di Settings tidak
    lengkap di Simulator sampai bahasa simulator diganti.
  - **Dugaan penyebab:** setelah instal ulang, aplikasi Settings belum mengenali aplikasi
    sehingga deep link jatuh ke halaman utama; setelah beberapa waktu tanpa instal ulang,
    halaman Notifications terbuka. Cocok dengan pola pengamatan di atas (halaman utama selalu
    setelah instal ulang). Keyakinan: sedang. Bahwa ini hanya terjadi di Simulator: belum
    diketahui. Bug di kode aplikasi: kecil kemungkinannya (aplikasi hanya meneruskan hasil
    plugin).
  - **Cara memastikan:** (1) saat mengetuk tombol, pantau log Settings dengan
    `xcrun simctl spawn booted log stream --level debug --predicate 'process == "Preferences"'`;
    (2) setelah instal ulang dan izin ditolak, buka Settings › Apps secara manual dan cek
    apakah SubsTrack dan halaman Notifications-nya sudah ada, lalu ketuk tombol;
    (3) instal ulang, tunggu sekitar 5 menit, lalu ketuk; (4) bandingkan dengan simulator
    iOS 18.6; (5) ulangi di iPhone sungguhan.
  - **Status:** diverifikasi di iPhone sungguhan pada 8 Des 2026 (tugas 7.4, putaran 7 di
    bawah). Keempat ketukan membuka halaman Notifications SubsTrack, jadi dugaan "hanya terjadi
    di Simulator" terbukti untuk perangkat ini. Petunjuk umum di banner (6.6 (b)) tetap
    dipertahankan.
  - Sumber:
    [Apple — openNotificationSettingsURLString](https://developer.apple.com/documentation/uikit/uiapplication/opennotificationsettingsurlstring),
    [Apple — openSettingsURLString](https://developer.apple.com/documentation/uikit/uiapplication/opensettingsurlstring),
    [Apple Developer Forums 111030](https://developer.apple.com/forums/thread/111030),
    [Apple Developer Forums 696527](https://developer.apple.com/forums/thread/696527).
  - **Temuan tambahan, putaran 3 iOS** (setelah instal ulang; di instalasi sebelumnya izin
    sempat diberikan): banner tampil dan "Buka pengaturan" membuka halaman Notifications
    aplikasi, tetapi sakelar Allow Notifications di sana tampak **menyala**. Pada saat yang
    sama izin sebenarnya mati: daftar terjadwal kosong (6.2b-B1) dan notifikasi uji
    menampilkan "Izin notifikasi ditolak" (6.2b-B3). Setelah sakelar dimatikan lalu dinyalakan,
    izin benar-benar aktif dan banner hilang sendiri. Kesimpulan: Settings di simulator
    menampilkan status sisa instalasi sebelumnya; aplikasi kita benar. Ini mendukung dugaan
    "Settings belum memperbarui data aplikasi yang baru diinstal ulang".
  - **Pelajaran untuk uji:** setelah instal ulang, patokan status izin adalah notifikasi uji
    (Pengaturan › "Kirim notifikasi uji") dan daftar terjadwal, bukan sakelar di Settings.
- **Build debug di iOS 14+:** aplikasi Flutter mode debug tidak bisa dibuka dari ikonnya, jadi
  "buka lagi" di iOS harus lewat `flutter run`, dan kembali dari Settings harus lewat tautan
  "◀ SubsTrack" atau app switcher. Ini keterbatasan build debug, bukan bug aplikasi.
  Langkah iOS di bagian awal, 6.4b-7, 6.3-1, 6.1-4, 6.4a-4, dan 6.4a-5 sudah diperbarui.
- **Putaran 7, iPhone asli (tugas 7.4 (b) dan (d), 8 Des 2026, H = 8 Des 2026).** iPhone 16 Pro,
  iOS 27.2.1, build debug. Persiapan dan kendala ada di 1.6.

  | Langkah | Skenario | Hasil |
  |---|---|---|
  | A1 | Instal pertama, tambah D1 Netflix, **Allow** | ✅ Dialog izin muncul. Daftar terjadwal: Netflix 15 Des 2026 09.00. Notifikasi uji tampil. |
  | A2 | Hapus aplikasi, lalu pasang ulang (`flutter run`) | ✅ Beranda kosong, tanpa dialog izin, tanpa banner. Trust harus diulang (1.6). |
  | A3 = 6.4a-2 | Tambah D3 Canva, **Don't Allow** | ✅ Dialog izin muncul lagi (iOS tidak mengingat izin instalasi lama). Banner tampil di atas. Daftar terjadwal kosong. |
  | A4 = 6.2b-B3 | Kirim notifikasi uji | ✅ Tanpa dialog. Snackbar "Izin notifikasi ditolak. Aktifkan di Pengaturan HP." |
  | A5 = 6.4a-3 | "Buka pengaturan" 4 kali: (a) ketukan pertama setelah pasang ulang, (b) ketukan kedua, (c) setelah Settings ditutup dari app switcher, (d) 5 menit setelah (c) | ✅ Keempatnya membuka halaman Notifications SubsTrack. Sakelar Allow Notifications mati. |
  | A6 | Settings › Apps › SubsTrack › Notifications dibuka manual | ✅ Sakelar mati, sesuai status sebenarnya (A3, A4) |
  | A7 = 6.4a-4 | Nyalakan izin di Settings, lalu buka aplikasi lagi (`flutter run`, jadi lewat jalur 6.3, bukan resume) | ✅ Banner hilang. Daftar terjadwal: Canva 11 Des 2026 09.00 dan 13 Des 2026 09.00, tanpa entri ganda. Notifikasi uji tampil tanpa dialog. |

  - **6.4a-3 di iPhone asli: ✅.** Halaman utama Settings yang terlihat di simulator tidak
    muncul di iPhone, termasuk tepat setelah pasang ulang. Ketidakkonsistenan 6.4a-3 adalah
    perilaku iOS Simulator.
  - **7.4 (d): sakelar di Settings cocok dengan status sebenarnya** setelah pasang ulang
    (izin pernah diberikan di instalasi sebelumnya). Sakelar "menyala padahal izin mati" di
    simulator tidak terulang. Patokan uji tetap notifikasi uji dan daftar terjadwal.
  - **Belum teruji di iPhone asli:** refresh banner saat kembali dari Settings (BR-07, 6.4a-4,
    dan 6.4a-5), karena build debug tertutup di latar belakang (1.6). Dijadwalkan dengan build
    release setelah 7.4 (c).
- **Putaran 8, iPhone asli, build release (tugas 7.4 (c)), disiapkan 8 Des 2026.** Instal bersih
  dengan `flutter build ios --release` lalu `flutter install` (aplikasi tidak dibuka otomatis).

  | Langkah | Yang dilakukan | Hasil |
  |---|---|---|
  | B1 | Hapus aplikasi debug | ✅ |
  | B2 | Trust ulang, buka dari ikon | ✅ Terbuka normal dari ikon, Beranda kosong, tanpa dialog izin. Tombol debug tidak ada di Pengaturan. |
  | B3 | T1 Netflix (ACTIVE, Bulanan, Rp54.990, ditagih 12 Des 2026, pengingat 3 hari), T2 Canva (trial 8–11 Des 2026, Rp95.000 Bulanan), T3 Duolingo (trial 8–9 Des 2026, Rp60.000 Bulanan) | ✅ Dialog izin muncul sekali (saat simpan Netflix), **Allow**. Tanpa banner. Total per bulan Rp54.990, langganan aktif 1, trial terdekat Duolingo. |
  | B4 | Notifications SubsTrack (Immediate Delivery, Lock Screen, Notification Center, Banners), Scheduled Summary, Focus | ✅ Sudah sesuai, tidak ada yang diubah |
  | B5 | Tutup SubsTrack dari app switcher | ✅ 8 Des 2026 |
  | B6 | 9 Des 2026 pukul 09.00: tiga notifikasi T1 (H-3), T2 (trial H-2), T3 (trial hari terakhir) | ✅ Ketiganya tampil 9 Des 2026 pukul 09.00 (tangkapan layar pukul 09.01, "1m ago"). SubsTrack tidak dibuka sejak B5. Teks di bawah tabel. |
  | B7 = 6.4a-5 | Mulai dari tab Langganan (penanda bahwa aplikasi tidak dimulai ulang). Ke layar beranda HP, matikan Allow Notifications di Settings › Apps › SubsTrack › Notifications, kembali lewat app switcher | ✅ 9 Des 2026. Tab Langganan masih terbuka tanpa splash (aplikasi tidak dimulai ulang). Di tab Beranda banner "Pengingat tidak aktif" sudah tampil. |
  | B7a | Uji tambahan, izin masih mati: tambah "Tes BR07" (ACTIVE, Bulanan, Rp10.000, ditagih 13 Des 2026, pengingat 3 hari) | ✅ Tersimpan normal, tanpa dialog izin iOS (BR-07: dialog hanya sekali, sudah di B3). Banner tetap tampil. |
  | B8 = 6.4a-4 | Dari Beranda: banner › "Buka pengaturan", nyalakan Allow Notifications, kembali lewat "◀ SubsTrack" | ✅ 9 Des 2026. Tanpa dialog, halaman Notifications SubsTrack langsung terbuka. Setelah izin dinyalakan dan kembali lewat "◀ SubsTrack", banner hilang sendiri tanpa splash; total per bulan bertambah Rp10.000 (Tes BR07). SubsTrack lalu ditutup dari app switcher. |
  | B9 | 10 Des 2026 pukul 09.00: notifikasi "Tagihan Tes BR07 3 hari lagi" | ✅ 10 Des 2026 sekitar pukul 09.00, di layar kunci, aplikasi tertutup sejak B8: "Tagihan Tes BR07 3 hari lagi" — "Rp10.000 akan ditagih pada 13 Des 2026." Penjadwalan ulang setelah izin dinyalakan terbukti (BR-07, BR-11). |

  - **Teks B6** (iPhone dalam mode senyap; ketiganya tampil di layar kunci, dikelompokkan di
    bawah "SubsTrack"):
    - "Tagihan Netflix 3 hari lagi" — "Rp54.990 akan ditagih pada 12 Des 2026." (US-04 AC1)
    - "Trial Canva berakhir 2 hari lagi" — "Mulai 11 Des 2026 ditagih Rp95.000 / bulan.
      Batalkan sebelum itu bila tidak ingin lanjut." (US-12 AC2, H-2)
    - "Trial Duolingo berakhir hari ini" — "Batalkan hari ini bila tidak ingin ditagih
      Rp60.000 / bulan." (US-12 AC2, hari terakhir)
  - **6.1-4 di build release:** mengetuk notifikasi membuka aplikasi normal dari keadaan
    tertutup, tanpa crash. Ini melengkapi 6.1-4 iOS yang sebelumnya hanya diuji dari latar
    belakang (batasan build debug).
  - **Batasan B7–B8 di build release:** tombol debug ("Daftar terjadwal", "Kirim notifikasi
    uji") tidak ada, jadi penjadwalan ulang setelah izin dinyalakan (bagian BR-11 dari 6.4a-4)
    tidak bisa dilihat langsung. Sudah terbukti di build debug (putaran 7 A7 dan 6.4a-4 di
    Simulator).
  - **Kenapa B7a dan B9:** pengingat Canva 11 Des sudah tercatat sebelum izin dimatikan, dan
    iOS biasanya hanya menahan (tidak menghapus) jadwal lama saat izin mati, jadi kemunculannya
    belum membuktikan penjadwalan ulang. Sebaliknya, jadwal yang dibuat saat izin ditolak tidak
    tercatat sama sekali di iOS (6.4a-2: daftar terjadwal kosong). Jadi notifikasi Tes BR07
    (B9) hanya bisa tampil bila aplikasi menjadwalkan ulang setelah izin dinyalakan kembali
    (refresh saat resume, BR-07 dan BR-11). B9 tampil 10 Des 2026, lalu langganan Tes BR07
    dihapus dari iPhone. Putaran 8 selesai; 7.4 ditutup.

Ringkasan ini sudah disalin ke `docs/progress.md` dan 6.5 sudah dicentang di `docs/roadmap.md`.
Tindak lanjut temuan ada di tugas 6.6.
