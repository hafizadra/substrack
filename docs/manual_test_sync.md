# Uji manual sinkronisasi langganan (B.3, tugas B.3.7)

Satu putaran berurutan dari data bersih dengan **dua perangkat di akun yang sama**:

- **A** = emulator Android (`Medium_Phone`, Android 16);
- **B** = iOS Simulator (iPhone 16).

Setiap skenario melanjutkan keadaan skenario sebelumnya, jadi urutannya jangan diubah.
Kriteria SY-1 … SY-16 ada di `docs/requirements.md` bagian 3; matriksnya (test otomatis +
nomor MTS) di `docs/acceptance_test_mvp.md` bagian 5. Dokumen ini merangkum uji manual
B.3.3–B.3.6 (`docs/progress.md`) menjadi satu putaran. Uji iPhone asli (B.3.H) ada di
bagian 4 dan dijalankan pemilik.

Pembagian kerja: **perintah terminal** (server, adb, simctl, MySQL, pembaca sqlite/prefs/
pengingat) dijalankan agent; **layar** oleh pemilik. Skrip pembaca dan pengamat ada di luar
repo.

> **Server adalah sumber kebenaran** (`docs/architecture.md` 7.4.7)
>
> - Setelah B.3, data di server yang menentukan; data di HP adalah salinan ditambah antrean
>   yang belum terkirim. Mengosongkan database server **menghapus langganan yang sudah
>   tersinkron dari HP** pada pull berikutnya, beserta pengingatnya. Ini disengaja (SY-16) dan
>   hanya diuji di MTS-13.
> - **Jangan pernah membuat ulang database server** (`DROP`, `TRUNCATE`, database `substrack`
>   baru, atau volume MySQL baru) setelah ada data. `id` langganan dan akun mulai lagi dari 1,
>   padahal HP masih menyimpan `remoteId` dan `last_user_id` lama (batasan yang diketahui,
>   architecture.md 7.4.7). Data uji dihapus dengan `DELETE` biasa, yang tidak mengembalikan
>   AUTO_INCREMENT ke 1.
> - Uji sesi berakhir (401) memakai **secret JWT sementara**, bukan menghapus akun.

## 1. Persiapan

### 1.1 Server

Sama dengan `docs/manual_test_auth.md` 1.1 dan 1.5 (MySQL, `./mvnw spring-boot:run`, cek
`/actuator/health`, secret sementara untuk 401). Aplikasi dijalankan dengan `flutter run -d
<id>` (ID perangkat eksplisit, supaya iPhone asli yang mungkin terhubung tidak ikut dipakai).

### 1.2 Akun uji

Satu akun untuk A dan B, ditambah satu akun lain untuk SY-14:

| Peran | Email | Password |
|---|---|---|
| Akun utama | `b37@substrack.test` | `rahasia1` |
| Akun lain (MTS-12) | `b37lain@substrack.test` | `rahasia1` |

Bila putaran diulang, pakai email baru; akun lama dihapus lewat MySQL di bagian Penutup.

### 1.3 Data bersih

- A: `adb shell pm clear com.hafizadra.subscription_tracker` (database, prefs, token).
- B: `xcrun simctl uninstall <id> com.hafizadra.subscriptionTracker`.
- Pastikan tidak ada akun `b37%` di server.
- **Izin notifikasi diberikan lebih dulu** di kedua perangkat: dialog izin Android dan panel
  notifikasi memicu resume, sehingga pemicu yang sedang diamati bisa tertukar.
- Agent mengukur selisih jam emulator dengan Mac sebelum mulai ("Terakhir disinkronkan"
  memakai jam perangkat).

### 1.4 Alat bantu

- Tutup/buka dan kembali dari latar belakang: `manual_test_auth.md` 1.4. Pemicu resume
  hanya berjalan bila putaran terakhir lebih dari 1 menit lalu (atau putaran terakhir
  berhenti).
- "Sinkronkan sekarang": Pengaturan → Akun.
- Daftar pengingat terjadwal: Pengaturan → alat debug → "Lihat notifikasi terjadwal".
- Plist preferensi Simulator bisa tertinggal beberapa detik; agent membaca ulang sebelum
  menyimpulkan.

## 2. Langkah uji

Kolom **Hasil**: ✅ lulus, ❌ gagal (tulis temuannya di bagian 3), — tidak berlaku.

| ID | SY | Perangkat | Langkah | Hasil yang diharapkan | Hasil |
|---|---|---|---|---|---|
| MTS-01 | SY-15, SY-2 | A | (a) Agent memasang **build tahap 1** dari commit `ac04bfc` (worktree sementara di luar repo) ke A yang sudah bersih. Pemilik menambah 4 langganan: Netflix Rp54.990 Bulanan, Spotify Rp54.990 Bulanan dengan pengingat 1 hari, Canva **free trial** (harga setelah trial Rp95.000), iCloud Rp150.000 **Tahunan** dengan pengingat Mati. Screenshot daftar, Dashboard, dan notifikasi terjadwal. (b) Agent memasang build HEAD **tanpa uninstall**. (c) Pemilik **Daftar** `b37` di A. | (a) Data tahap 1 tersimpan (`user_version` 1). (b) Layar Masuk (login wajib sejak B.2); logcat "migrasi database v1 → v2 selesai, 4 langganan ditandai pendingCreate"; `user_version` 2. (c) Dashboard dengan 4 langganan sama persis dengan screenshot; pemberitahuan **"4 langganan di HP ini disimpan ke akunmu."** sekali; MySQL 4 baris akun b37, `synced` di A; notifikasi terjadwal sama dengan screenshot. Tutup lalu buka A → pemberitahuan tidak muncul lagi, tanpa POST. || ✅ 10 Des 2026. Log migrasi "4 langganan ditandai pendingCreate", 19 kolom lama identik; SnackBar unggah sekali; MySQL id 31–34; pengingat sama dengan sebelum migrasi |
| MTS-02 | SY-4 | B | Pemilik **Masuk** `b37` di B. | Dashboard B berisi 4 langganan yang sama, **tanpa** pemberitahuan unggah pertama, tanpa POST (MySQL tetap 4 baris, `MAX(id)` tetap). Daftar notifikasi terjadwal B setara dengan A (iCloud tanpa pengingat). || ✅ Tanpa SnackBar dan tanpa POST; izin notifikasi iOS diberikan lewat banner setelah masuk; isi pengingat sama dengan A (ID beda, ID lokal B) |
| MTS-03 | SY-4 | A → B | (a) A: tambah **Disney+** Rp39.000 Bulanan, ubah Netflix menjadi Rp65.000, hapus Spotify. (b) B: kembali dari latar belakang (> 1 menit sejak putaran terakhir) atau "Sinkronkan sekarang". | (a) Tanpa pesan; dalam ±2 detik MySQL berisi Disney+, Netflix 65.000, tanpa Spotify (debounce). (b) B menampilkan Disney+ dan Netflix Rp65.000, Spotify hilang; pengingat Spotify di B hilang, pengingat Disney+ ada, judul/isi pengingat Netflix ikut harga baru. || ✅ Tiap perubahan sampai di server ±2–3 detik setelah disimpan; B menarik lewat resume; pengingat kedua HP mengikuti |
| MTS-04 | SY-1, SY-10 | A, B | (a) Agent mematikan server. (b) A: tambah **YouTube Premium** Rp59.000, ubah Disney+ Rp45.000, hapus Canva. (c) A: Pengaturan → Akun, lalu "Sinkronkan sekarang". (d) Agent menyalakan server; A "Sinkronkan sekarang". (e) B "Sinkronkan sekarang". | (b) Tambah, ubah, hapus berjalan seperti biasa, **tanpa pesan error**. (c) "3 perubahan belum terkirim"; tombol → "Server tidak dapat dihubungi. Periksa koneksi lalu coba lagi."; waktu "Terakhir disinkronkan" tidak maju. (d) "Sinkronisasi selesai.", jumlah hilang, waktu maju; MySQL sesuai. (e) B sama dengan A. || ✅ "3 perubahan belum terkirim"; `remote_version` YouTube kosong (bukan -1); ketiganya terkirim dalam satu putaran, tanpa duplikat (id 36) |
| MTS-05 | SY-5 | A, B | (a) Agent memundurkan tanggal tagihan Netflix di server ke tanggal yang sudah lewat lewat curl (version naik). (b) B "Sinkronkan sekarang", lalu A "Sinkronkan sekarang" (rutinitas harian di keduanya memajukan tanggal). (c) Ulangi "Sinkronkan sekarang" di B. | Netflix di A, B, dan MySQL memakai tanggal tagihan berikutnya yang sama; **tidak ada** pemberitahuan "diperbarui dari perangkat lain" di A maupun B; version di kedua HP sama dengan server. || ✅ B memajukan dan mengirim (version 3), A menarik; tanpa pemberitahuan. Jalur "409 isi sama" hanya teruji otomatis |
| MTS-06 | SY-6 | A, B | (a) Agent mematikan server. (b) A: Netflix Rp60.000. B: Netflix Rp70.000. (c) Agent menyalakan server. A "Sinkronkan sekarang", **lalu** B "Sinkronkan sekarang". | B menampilkan **"Netflix diperbarui dari perangkat lain."** dan Netflix kembali Rp60.000; MySQL 60.000; A tanpa pemberitahuan. Pengingat Netflix di B berisi Rp60.000. || ❌ → ✅ Percobaan 1 (60.000 vs 70.000): konflik benar tetapi SnackBar tidak terlihat (temuan 1, bagian 3). Uji ulang dengan build berisi perbaikan (A 61.000, B 71.000): "Netflix diperbarui dari perangkat lain." ±4 detik lalu "Sinkronisasi selesai."; server 61.000 version 5; pengingat B Rp61.000 |
| MTS-07 | SY-7 | A, B | (a) Agent mematikan server. (b) A: hapus YouTube Premium. B: ubah YouTube Premium menjadi Rp65.000. (c) Agent menyalakan server. A "Sinkronkan sekarang", lalu B "Sinkronkan sekarang". | B menampilkan **"YouTube Premium sudah dihapus di perangkat lain."**; YouTube Premium hilang dari B beserta pengingatnya; pengingat lain di B tetap; tidak ada di MySQL. || ✅ Peran tertukar dari langkah tertulis: B menghapus, A mengubah 65.000; sinkron B lalu A; pemberitahuan tampil di A lalu "Sinkronisasi selesai."; pengingat YouTube (ID 60) hilang |
| MTS-08 | SY-8 | A | (a) Agent menutup A, menyisipkan baris **Tahunan tanpa bulan tagihan** ("Tes Gagal") ke sqlite A sebagai `pendingCreate`, lalu membuka A. (b) Pengaturan → Akun. (c) Ubah "Tes Gagal" lewat form (pilih bulan tagihan), simpan. | (a) Tanpa pesan error. (b) **"1 langganan gagal disinkronkan"** berwarna merah; langganan lain tetap terkirim; MySQL tanpa "Tes Gagal"; setelah "Sinkronkan sekarang" berikutnya MySQL tetap tanpa "Tes Gagal" dan jumlah gagal tetap 1 (tidak dikirim lagi). (c) Terkirim; baris gagal hilang; "Tes Gagal" muncul di MySQL dan di B setelah sinkron. Setelah itu dihapus di A. || ✅ `failed` dengan pesan server; tombol tidak mengirim ulang; bulan April dipilih di form → terkirim lewat debounce (id 37, clientRef sama); B menarik, lalu dihapus |
| MTS-09 | SY-11 | A | (a) Pastikan Akun tanpa "belum terkirim". Pengaturan → **Keluar** → Keluar. (b) Agent memeriksa A. (c) **Masuk** `b37` lagi di A. | (a) "Mengirim perubahan…" sekejap, tanpa dialog kedua, layar Masuk. (b) A: 0 langganan, 0 pengingat, status sinkron kosong, token hilang, `last_user_id` tetap; MySQL utuh. (c) Data tampil kembali dari pull; tanpa POST baru; tanpa pemberitahuan unggah pertama; pengingat A kembali. || ✅ Tanpa dialog kedua; A kosong (langganan, pengingat, status, token), `last_user_id` 22; masuk lagi tanpa POST, pengingat kembali |
| MTS-10 | SY-12 | B | (a) Agent mematikan server. B: ubah Netflix Rp61.000. (b) **Keluar** → Keluar → dialog kedua → **Batal**. (c) **Keluar** → Keluar → **Keluar dan hapus**. (d) Agent menyalakan server; Masuk `b37` di B. | (b) Dialog bergaya iOS "1 perubahan…", Batal tebal, "Keluar dan hapus" merah; Batal → tetap masuk, Netflix Rp61.000 `pendingUpdate`. (c) Layar Masuk; B kosong (langganan, pengingat, status, sesi); MySQL tetap 60.000. (d) Data dari server (Netflix 60.000). || ✅ Harga 62.000 (bukan 61.000, karena Netflix sudah 61.000 sejak MTS-06 ulang). Dialog "Perubahan belum terkirim" / "1 perubahan belum terkirim dan akan hilang bila keluar sekarang."; server tetap 61.000 |
| MTS-11 | SY-13 | A | (a) Agent mematikan server; A: ubah Disney+ Rp46.000. (b) Agent menyalakan server dengan **secret JWT sementara**; tutup lalu buka A. (c) Agent menyalakan server normal; Masuk `b37` di A. | (b) Layar Masuk dengan "Sesi tidak valid atau sudah berakhir. Silakan masuk kembali."; agent: langganan, `pendingUpdate` Disney+, pengingat, `last_user_id` tetap. (c) Tanpa dialog; Disney+ 46.000 sampai ke server tanpa menekan tombol. || ✅ Layar Masuk "Sesi tidak valid…"; data, `pendingUpdate`, pengingat tetap, token hilang; 46.000 terkirim tanpa tombol setelah masuk |
| MTS-12 | SY-14 | A | (a) Ulangi MTS-11 (a)–(b) dengan Disney+ Rp47.000. (b) Server normal; A: **Daftar** `b37lain` → dialog "Masuk dengan akun lain?" → **Batal**. (c) **Masuk** `b37lain` (akunnya sudah dibuat di (b)) → dialog yang sama → **Hapus dan masuk**. (d) Keluar; Masuk `b37` di A. | (b) Layar Masuk dengan "Masuk dibatalkan. Data akun sebelumnya tetap di HP ini."; data A utuh; `last_user_id` tetap akun b37. (c) Dashboard kosong; MySQL: `b37lain` 0 langganan, Disney+ b37 tetap 46.000 (perubahan 47.000 tidak pernah terkirim ke akun mana pun). (d) Data b37 kembali dari pull; tidak ada yang terunggah ke b37lain. || ✅ Diulang dari awal setelah salah input (percobaan pertama masuk lagi sebagai b37, sehingga 47.000 terkirim ke b37 sesuai SY-13). Ulang dengan 48.000: Batal → "Masuk dibatalkan. Data akun sebelumnya tetap di HP ini."; Hapus dan masuk → A kosong, `last_user_id` 23; tidak ada baris 48.000 di server; b37lain 0 langganan |
| MTS-13 | SY-16 | A, B | **Terakhir dan sengaja merusak.** (a) A dan B "Sinkronkan sekarang". (b) Agent mematikan server; B: tambah **Belum Terkirim** Rp10.000. (c) Agent menghapus semua langganan akun b37 dengan `DELETE` (akun tetap; **bukan** `TRUNCATE`/`DROP`), lalu menyalakan server. (d) B "Sinkronkan sekarang", lalu A "Sinkronkan sekarang". | B: semua langganan tersinkron hilang beserta pengingatnya, "Belum Terkirim" bertahan dan terunggah. A: hanya "Belum Terkirim". MySQL: hanya "Belum Terkirim". Tanpa crash dan tanpa pesan error. || ✅ `DELETE` 3 baris (AUTO_INCREMENT tetap 38); kedua HP dan server hanya berisi "Belum Terkirim" (id 38); pengingat lain hilang |

**Penutup (agent):** hapus akun `b37` dan `b37lain` lewat MySQL (`DELETE`, langganan ikut
terhapus lewat ON DELETE CASCADE), cek sisa akun `b37%` 0 dan langganan yatim 0, hentikan
server dan sesi `flutter run`, hapus worktree tahap 1.

**Tanpa MTS:** SY-3 (POST yang jawabannya hilang) dan SY-9 (menyimpan saat putaran berjalan)
tidak bisa diatur waktunya dari layar. Buktinya test otomatis (matriks SY) dan uji live
B.3.2 (POST ulang dengan `clientRef` sama dijawab 200 dengan `id` sama).

## 3. Hasil

| Putaran | Perangkat | Tanggal | Hasil |
|---|---|---|---|
| MTS-01 – MTS-13 | A = emulator Android, B = iOS Simulator iPhone 16, akun `b37@substrack.test` | 10 Des 2026 | ✅ 13/13 (MTS-06 setelah perbaikan temuan 1) |
| Bagian 4 (B.3.H) | iPhone 16 Pro (iOS 27.2.1, hotspot, build release) + emulator Android, akun presentasi `demo@substrack.com` | 11 Des 2026 | ✅ Langkah 1–10 (langkah 9 lewat instal bersih MTA dan penutup) |

**Temuan:**

1. **MTS-06 (10 Des 2026), ❌ → diperbaiki, menunggu MTS ulang.** Konflik terjadi dan
   diselesaikan benar (server hanya menerima PUT dari A; B kembali 60.000 `synced` version 4;
   pengingat Netflix di B Rp60.000), tetapi SnackBar "Netflix diperbarui dari perangkat lain."
   tidak terlihat di B: hanya "Sinkronisasi selesai.". Penyebab: `sync_status_tile.dart`
   memanggil `hideCurrentSnackBar()` sebelum menampilkan pesan tombol, sehingga pemberitahuan
   yang tampil selama putaran (lewat `ScaffoldMessenger` yang sama, `app.dart`) langsung
   ditutup. Berlaku untuk setiap pemberitahuan sinkron saat putaran dipicu tombol (SY-6, SY-7,
   juga SY-2); pemicu otomatis tidak terdampak (B.3.5 skenario 7 lulus lewat debounce).
   Perbaikan: `hideCurrentSnackBar()` dihapus, pesan tombol antre di belakang pemberitahuan.
   Test baru `app_sync_notices_test` › "tombol "Sinkronkan sekarang": pemberitahuan dari
   putaran itu tetap tampil, …" (Android dan iOS) gagal dengan kode lama dan lulus setelah
   perbaikan. MTS-06 diulang dengan Netflix 61.000 (A) vs 71.000 (B).

**Putaran bagian 4 (B.3.H, 11 Des 2026):** tanpa temuan.

- Urutan: B.3.H lebih dulu, lalu MTA bagian 4 dengan akun uji, lalu masuk lagi ke akun
  presentasi (4.1 langkah 4). Unggah pertama harus jatuh ke akun presentasi, dan MTA-01 butuh
  instal bersih yang baru aman setelah data demo ada di server.
- Data tahap 1 (build `ac04bfc`): Netflix 54.990 dan Spotify 54.990 bulanan, YouTube Premium
  59.000 bulanan, iCloud 150.000 tahunan, Canva Pro trial (95.000 setelah trial). Build HEAD
  dipasang tanpa menghapus aplikasi → layar Masuk (SY-15) → **Daftar** akun presentasi →
  "5 langganan di HP ini disimpan ke akunmu." sekali; MySQL id 39–43, isi sama.
- Tutup–buka dan kembali dari latar belakang: tanpa pemberitahuan lagi, tanpa POST.
- Emulator masuk ke akun yang sama: 5 langganan, tanpa POST (SY-4). Netflix 65.000 di
  emulator sampai ke iPhone lewat resume, lalu dikembalikan ke 54.990 (server version 2).
- Penutup: setelah MTA, masuk ke akun presentasi di iPhone yang baru dipasang ulang → 5
  langganan ditarik dari server, tanpa dialog ganti akun (antrean kosong) dan tanpa unggah.
  Pengingat tidak bisa dilihat di build release; pengingat pertama 14 Des 2026 (3 hari
  sebelum tagihan 17 Des). Akun presentasi dibiarkan.

## 4. iPhone asli lewat hotspot (B.3.H, oleh pemilik)

Digabung dengan B.2.H dalam satu sesi: B.3.H dijalankan **langsung setelah**
`docs/manual_test_auth.md` bagian 4 (MTA di iPhone). Build saat ini sudah memuat B.3, jadi
memasangnya untuk B.2.H sekaligus memigrasikan dan (saat masuk pertama) mengunggah data
iPhone. Karena itu persiapan data di bawah dikerjakan **sebelum** build baru dipasang.

### 4.1 Sebelum memasang build baru (di build tahap 1 yang sekarang terpasang)

1. Hapus semua langganan uji 7.4 lewat layar (detail → Hapus).
2. Isi 4–6 langganan demo yang realistis, **termasuk satu free trial dan satu tahunan**
   (misalnya Netflix, Spotify, YouTube Premium, iCloud+ tahunan, Canva trial). Atur pengingat
   bervariasi (bawaan, 1 hari, mati).
3. Screenshot daftar, Dashboard, satu detail trial, dan (bila ada) daftar notifikasi iOS
   terjadwal sebagai pembanding.
4. Tentukan akun presentasi. **Akun yang pertama masuk di iPhone menerima semua data tahap 1
   di iPhone** (SY-2), jadi masuklah pertama kali dengan akun yang akan dipakai untuk
   presentasi, bukan akun uji MTA. Bila MTA bagian 4 butuh akun uji baru, kerjakan MTA itu
   **setelah** unggah pertama ke akun presentasi selesai, lalu masuk kembali ke akun
   presentasi; ingat bahwa Keluar menghapus data dari iPhone (S7) dan data kembali dari
   server saat masuk lagi.

### 4.2 Memasang dan memeriksa

1. Mac dan iPhone di hotspot yang sama; server menyala; dari Mac
   `curl http://$(ipconfig getifaddr en0):8080/actuator/health` → `UP`.
2. `./scripts/run_device.sh --release` **tanpa menghapus aplikasi** (menghapus aplikasi
   membuang data tahap 1). Izinkan Jaringan Lokal bila ditanya.
3. **SY-15:** layar Masuk muncul (login wajib). Sebelum masuk, data belum terlihat; itu
   normal.
4. Masuk dengan akun presentasi → Dashboard berisi semua langganan demo, sama dengan
   screenshot; pemberitahuan **"N langganan di HP ini disimpan ke akunmu."** sekali.
5. Agent memeriksa MySQL: N baris untuk akun itu, isi sama (nama, harga, siklus, tanggal,
   trial, pengingat).
6. Pengingat: notifikasi terjadwal tetap ada (Pengaturan iOS tidak menampilkannya; cukup
   tunggu satu pengingat berikutnya atau bandingkan setelah sinkron di emulator).
7. Emulator Android masuk ke akun yang sama → data iPhone tampil (SY-4).
8. Build release: tutup lalu buka iPhone, dan kembali dari latar belakang → tanpa
   pemberitahuan unggah pertama lagi, tanpa error. Ubah satu harga di emulator →
   muncul di iPhone setelah kembali dari latar belakang (> 1 menit).
9. Opsional: Keluar di iPhone → iPhone kosong → Masuk lagi → data kembali dari server.
10. Catat hasil di bagian 3 dan `docs/progress.md`. Data demo dibiarkan di akun presentasi.
