# Uji acceptance criteria MVP (tugas 7.3)

US-01 (tahap 2, tugas B.2.9) ada di bagian 4; sinkronisasi SY-1 … SY-16 (tugas B.3.7) di bagian 5;
Profil US-17 PR-1 … PR-9 (tugas P.1.6) di bagian 6.

Uji ulang semua acceptance criteria (AC) tahap 1: US-02, US-04, US-05, US-07, US-12. Teks AC
dikutip apa adanya dari `docs/requirements.md` bagian 3. Untuk setiap AC, dokumen ini mencatat
bukti otomatis (test), bukti manual (skenario yang sudah lulus di
`docs/manual_test_reminders.md`, disingkat MTR), dan uji manual baru (AT-xx) untuk AC yang
buktinya belum lengkap.

- **Perangkat uji AT:** emulator Android `Medium_Phone` (Android 16, API 36), build debug
  (`flutter run`). Persiapan, perintah adb, dan cara membaca jadwal sama dengan MTR bagian 1;
  tidak disalin ke sini.
- **iOS:** AT tidak dijalankan di iOS. Alasannya, logika yang diuji sama di kedua platform
  (Dart), dan tampilan iOS sudah diuji di 6.5 (MTR) dan 7.1 (`accessibility_test.dart`,
  `text_scale_test.dart`).
- **Status:** ✅ terbukti · ◐ sebagian · ✗ belum ada bukti · ⏭ ditunda ke tugas lain.
- Nama test ditulis sebagai `file` › "nama test" (atau › group bila seluruh group relevan).
  Semua file test ada di `test/`.

## 1. Matriks keterlacakan

Kolom **Status** berisi status sebelum AT dijalankan → status akhir. Status akhir diisi
setelah putaran AT selesai (bagian 3).

### US-02 — Tambah langganan

| AC | Bukti otomatis | Bukti manual | Status | Catatan |
|---|---|---|---|---|
| **1.** Jika nama, biaya, siklus, atau tanggal pembayaran kosong, ketika saya menekan Simpan, maka kolom tersebut ditandai dan data tidak disimpan. | `subscription_form_screen_test` › "field kosong ditandai saat Simpan"; `subscription_form_view_model_test` › "input tidak valid ditolak dan tidak disimpan" | AT-02 | ◐ → ✅ | Siklus selalu berisi nilai bawaan (Bulanan) dan tidak bisa dikosongkan, jadi yang bisa kosong hanya nama, biaya, dan tanggal. |
| **2.** Jika biaya > 0 dan siklusnya mingguan, bulanan, triwulanan, atau tahunan, ketika saya menekan Simpan, maka langganan muncul di daftar dengan status ACTIVE. | `subscription_form_view_model_test` › "menyimpan ACTIVE dengan biaya, anchor, dan statusChangedAt (US-02 AC2, BR-03, BR-08)"; `subscription_form_screen_test` › "tambah dari daftar lalu kembali dengan langganan baru" | MTR 6.2b-A1, A2, A4; AT-04 | ✅ | |
| **3.** Jika biaya ≤ 0, bukan angka, atau > Rp100.000.000, ketika saya menekan Simpan, maka muncul pesan validasi dan data tidak disimpan. *(adaptasi, BR-08)* | `currency_format_test` › group `validateIdr`; `subscription_form_screen_test` › "biaya tidak valid ditolak", "biaya sangat panjang ditolak dengan pesan maksimal"; `thousands_separator_input_formatter_test` › group "hasil lolos parseIdr dan validateIdr (BR-08)"; `app_database_test` › "harga di luar 1..100.000.000 (BR-08)" | AT-03 | ◐ → ✅ | Formatter membuang karakter selain angka, jadi "bukan angka" tidak bisa diketik di HP. Pesan "Masukkan angka bulat…" hanya terbukti lewat test. |
| **4.** Mata uang selalu IDR pada tahap 1. *(adaptasi: AFL 1 menyebut IDR sebagai bawaan)* | `currency_format_test` › "memakai Rp tanpa spasi, titik ribuan, tanpa desimal"; `subscription_form_screen_test` › "kolom biaya memakai prefix "Rp" dan keyboard angka" | AT-04 | ✅ | |
| **5.** Jika saya memilih kategori dari daftar bawaan, ketika saya menyimpan, maka langganan masuk ke tepat satu kategori; jika tidak memilih, masuk "Tanpa Kategori". | `subscription_form_view_model_test` › "menyimpan ACTIVE dengan biaya, anchor, …" (`categoryId`), "pengingat mati dan Tanpa Kategori disimpan sebagai null"; `subscription_form_screen_test` › "kategori: "Tanpa Kategori" dan kategori dari repository"; `app_database_test` › "kategori bawaan terisi tepat 6 (US-02 AC5)"; `subscription_detail_view_model_test` › "pengingat mati dan tanpa kategori" | AT-04 | ◐ → ✅ | |

### US-04 — Pengingat sebelum tagihan

| AC | Bukti otomatis | Bukti manual | Status | Catatan |
|---|---|---|---|---|
| **1.** Jika langganan ACTIVE, ketika tersisa 3 hari sebelum tanggal pembayaran, maka saya menerima notifikasi pukul 09.00 waktu setempat berisi nama layanan dan nominalnya. | `reminder_planner_test` › "H-3 bawaan pada pukul 09.00, nominal = priceIdr"; `local_notification_service_test` › group "reminderDateTime — BR-04: pukul 09.00 waktu setempat"; `reminder_messages_test` › "H-3: nama, sisa hari, nominal, dan tanggal tagihan"; `scheduling_subscription_repository_test` › "ACTIVE: satu pengingat tagihan H-3 berisi nama dan nominal" | MTR 6.2b-A3, 6.2a-1; AT-14 (opsional); 7.4 Putaran B (B6) | ◐ → ✅ | Jadwal dan teks terbukti lewat test. Pengingat sungguhan terbukti di iPhone asli (build release, 9 Des 2026): "Tagihan Netflix 3 hari lagi" — "Rp54.990 akan ditagih pada 12 Des 2026." tampil pukul 09.00 tanpa aplikasi dibuka (MTR putaran 8, B6). Di Android jadwalnya inexact dengan jendela sampai 1 jam; pengingat sungguhan di Android tidak diuji (AT-14 opsional). |
| **2.** Jika saya mengubah pengingat menjadi 1 atau 7 hari sebelumnya, atau mematikannya, ketika saya menyimpan, maka pengingat berikutnya mengikuti pengaturan baru. | `reminder_planner_test` › "H-1 dan H-7 mengikuti reminderDaysBefore"; `scheduling_subscription_repository_test` › "jarak pengingat diubah: mengikuti pengaturan baru", "pengingat dimatikan: jadwal lama dibatalkan" | MTR 6.2a-2 (1 hari), 6.2a-3 (Mati), 6.2a-4; AT-10 (7 hari) | ◐ → ✅ | |
| **3.** Jika langganan PAUSED, CANCELLED, atau EXPIRED, ketika tanggal pembayarannya mendekat, maka aplikasi tidak mengirim pengingat. | `reminder_planner_test` › "PAUSED, CANCELLED, EXPIRED tidak diingatkan", "PAUSED, CANCELLED, EXPIRED tidak pernah, walaupun hari terisi"; `scheduling_subscription_repository_test` › "${status.name}: pengingat tagihan dibatalkan" (3 kasus) | MTR 6.2a-9 (CANCELLED) | ✅ | Di tahap 1, PAUSED dan EXPIRED tidak bisa dibuat lewat UI (MTR 3.10), jadi bukti manual hanya untuk CANCELLED. |
| **4.** Untuk satu siklus tagihan, pengingat yang sama hanya muncul satu kali. *(adaptasi, BR-05)* | `reminder_planner_test` › "hanya satu pengingat tagihan per langganan"; `subscription_maintenance_service_test` › "jadwal yang sudah benar tetap ada", "ACTIVE yang dimajukan dijadwalkan untuk siklus baru (BR-05)"; `scheduling_subscription_repository_test` › "tanggal diubah: jadwal diganti dengan ID yang sama" | MTR 6.2a-2, 6.3-1, 6.4a-4; AT-09 | ✅ | |
| **5.** Jika izin notifikasi ditolak, ketika saya membuka dashboard, maka muncul banner yang menjelaskan bahwa pengingat tidak aktif dan tombol untuk membuka pengaturan. *(adaptasi, BR-07)* | `dashboard_screen_test` › group "banner izin notifikasi (US-04 AC5)"; `reminder_banner_view_model_test` › group "kapan banner tampil (US-04 AC5)", group "tombol "Buka pengaturan" (BR-07)"; `notification_permission_status_provider_test` › group "refresh saat resume (US-04 AC5, BR-11)" | MTR 6.4a-2, 6.4a-3 (✅ Android, ❌ iOS Simulator, ✅ iPhone asli), 6.4a-5, 6.4a-6, 6.2b-C2; 7.4 Putaran A; 7.4 Putaran B (B7, B7a, B8, B9) | ◐ → ✅ | Banner terbukti di kedua platform. Di iOS Simulator tombol kadang membuka halaman utama Settings. Di iPhone asli (iOS 27.2.1, 8 Des 2026) 4 dari 4 ketukan membuka halaman Notifications SubsTrack, termasuk tepat setelah pasang ulang (7.4 (b) ✅, MTR bagian 4, putaran 7). Masih ◐ karena BR-07 juga meminta banner hilang atau muncul sendiri saat kembali dari Settings (izin diperiksa ulang saat aplikasi kembali dari latar belakang). Bagian ini tidak bisa diuji dengan build debug di iPhone asli, karena build debug tertutup di latar belakang (MTR 1.6), jadi diuji dengan build release pada 9 Des 2026: banner muncul sendiri saat izin dimatikan (B7 = 6.4a-5) dan hilang sendiri saat izin dinyalakan (B8 = 6.4a-4), keduanya tanpa aplikasi dimulai ulang. Penjadwalan ulang juga terbukti: "Tes BR07" ditambahkan saat izin mati (B7a), dan notifikasinya "Tagihan Tes BR07 3 hari lagi" — "Rp10.000 akan ditagih pada 13 Des 2026." tampil di layar kunci 10 Des 2026 sekitar pukul 09.00 saat aplikasi tertutup (B9). Notifikasi ini hanya bisa tampil bila aplikasi menjadwalkan ulang setelah izin dinyalakan. |

### US-05 — Ubah atau hapus langganan

| AC | Bukti otomatis | Bukti manual | Status | Catatan |
|---|---|---|---|---|
| **1.** Jika saya mengubah biaya, ketika saya menyimpan, maka daftar dan total di dashboard menampilkan biaya baru. | `subscription_form_screen_test` › "alur penuh: ubah biaya → daftar dan dashboard menampilkan biaya baru" (baru, 7.3), "alur penuh: detail → Ubah → simpan → detail berubah" | AT-06 | ◐ → ✅ | |
| **2.** Jika saya menekan Hapus lalu mengonfirmasi di dialog, maka langganan beserta pengingat terjadwalnya terhapus. | `subscription_detail_screen_test` › "dialog Hapus lalu Hapus menghapus dan menutup detail", "alur penuh: daftar → detail tanpa NavigationBar → hapus → kembali ke daftar"; `scheduling_subscription_repository_test` › "membatalkan semua slot notifikasi langganan itu" | MTR 6.2a-10; AT-07 | ✅ | |
| **3.** Jika dialog konfirmasi muncul dan saya menekan Batal, maka tidak ada yang terhapus. | `subscription_detail_screen_test` › "dialog Hapus lalu Batal tidak menghapus" | AT-08 | ◐ → ✅ | |
| **4.** Jika saya mengubah tanggal pembayaran atau siklus, ketika saya menyimpan, maka pengingat dijadwalkan ulang dan jadwal lama dibatalkan. | `scheduling_subscription_repository_test` › "tanggal diubah: jadwal diganti dengan ID yang sama", "siklus diubah: jadwal diganti dengan ID yang sama" (baru, 7.3); `subscription_form_view_model_test` › "anchor dihitung ulang bila tanggal atau siklus diganti" | AT-09 | ◐ → ✅ | |

### US-07 — Total pengeluaran

| AC | Bukti otomatis | Bukti manual | Status | Catatan |
|---|---|---|---|---|
| **1.** Jika saya punya beberapa langganan ACTIVE dengan siklus berbeda, ketika saya membuka dashboard, maka total dihitung menurut BR-01 dan BR-02. | `cost_calculator_test` › "mengalikan harga sesuai siklus", "empat siklus sekaligus (patokan AT-05)" (baru, 7.3), "TC-08: Rp100.000 bulanan + Rp1.200.000 tahunan", "hanya langganan ACTIVE yang dijumlahkan"; `dashboard_view_model_test` › "TRIAL, PAUSED, CANCELLED, EXPIRED tidak masuk total"; `dashboard_screen_test` › "TC-08: Rp200.000 per bulan dan Rp2.400.000 per tahun" | AT-05 | ◐ → ✅ | |
| **2.** Total tampil dalam format rupiah, contoh `Rp1.250.000`. *(adaptasi: total tahunan dihitung langsung dari biaya tahunan tiap langganan, lihat BR-01)* | `currency_format_test` › group `formatIdr`; `dashboard_screen_test` › "TC-08: Rp200.000 per bulan dan Rp2.400.000 per tahun" | AT-05 | ◐ → ✅ | |
| **3.** Jika saya menambah, mengubah, atau membatalkan langganan, ketika saya kembali ke dashboard, maka kedua total sudah diperbarui tanpa perlu menutup aplikasi. | `dashboard_screen_test` › "total diperbarui saat data berubah"; `dashboard_view_model_test` › "total berubah setiap kali watchAll mengirim daftar baru"; `subscription_form_screen_test` › "alur penuh: ubah biaya → daftar dan dashboard menampilkan biaya baru" (baru, 7.3) | AT-06, AT-07, AT-09, AT-13 | ◐ → ✅ | Di tahap 1, perubahan total dibuktikan lewat tambah, ubah, dan hapus. Pembatalan langganan ACTIVE baru ada di R2.3 (US-06). Satu-satunya pembatalan di tahap 1 adalah batal trial, dan TRIAL memang tidak masuk total (BR-02). |
| **4.** Jika tidak ada langganan ACTIVE, maka total menampilkan `Rp0` tanpa error. | `dashboard_screen_test` › "tanpa ACTIVE: Rp0 tanpa ajakan menambah", "belum ada langganan: Rp0 dan ajakan menambah"; `cost_calculator_test` › "daftar kosong menghasilkan Rp0", "tanpa langganan ACTIVE menghasilkan Rp0" | AT-01 | ◐ → ✅ | |

### US-12 — Catat free trial

| AC | Bukti otomatis | Bukti manual | Status | Catatan |
|---|---|---|---|---|
| **1.** Jika saya mengaktifkan opsi "Free trial" di formulir, ketika saya mengisi tanggal berakhir dan harga setelah trial lalu menyimpan, maka tersimpan dengan status TRIAL dan menampilkan "X hari lagi". | `subscription_form_view_model_test` › "menyimpan TRIAL dengan harga setelah trial dan anchor dari tanggal berakhir"; `subscription_form_screen_test` › "alur trial: tambah → detail → Ubah → simpan"; `subscription_detail_screen_test` › "TRIAL: label sisa hari dan tanggal berakhir"; `subscription_list_view_model_test` › "TRIAL: label "Trial" dan sisa hari ke trialEndDate"; `date_format_test` › ""X hari lagi" mulai 2 hari" | MTR 6.2a-7, 6.2a-8; AT-11 | ◐ → ✅ | |
| **2.** Jika item berstatus TRIAL, ketika tersisa 2 hari sebelum tanggal berakhir dan pada hari terakhir, maka saya menerima pengingat pukul 09.00 berisi harga yang akan ditagihkan. | `reminder_planner_test` › "H-2 dan H-0 dengan nominal setelah trial", "H-2 sudah lewat → hanya H-0"; `reminder_messages_test` › group "pengingat trial"; `scheduling_subscription_repository_test` › "TRIAL: H-2 dan H-0 dengan harga setelah trial" | MTR 6.2a-7, 6.2a-8, 6.4b-6; 7.4 Putaran B (B6) | ◐ → ✅ | Jadwal dan teks terbukti lewat test. Notifikasi sungguhan terbukti di iPhone asli (build release, 9 Des 2026 pukul 09.00): H-2 "Trial Canva berakhir 2 hari lagi" (Rp95.000) dan hari terakhir "Trial Duolingo berakhir hari ini" (Rp60.000), keduanya dengan harga setelah trial (MTR putaran 8, B6). |
| **3.** Jika tanggal berakhir sudah lewat dan saya belum menandainya, ketika aplikasi dibuka, maka trial dikonversi menurut BR-06. | `trial_resolver_test` › group `convertIfEnded`; `subscription_maintenance_service_test` › "trial yang sudah berakhir disimpan sebagai ACTIVE", "trial yang dikonversi mendapat pengingat tagihan (BR-06)"; `daily_maintenance_provider_test` › "hari ini sesudah trial berakhir: trial dikonversi" | AT-13 (= MTR OPS-6) | ◐ → ✅ | |
| **4.** Jika saya menekan "Saya sudah membatalkan trial ini", maka status menjadi CANCELLED dan pengingatnya dibatalkan. *(adaptasi: aplikasi tidak bisa tahu pembatalan di layanan asli)* | `subscription_detail_screen_test` › "konfirmasi batal trial: CANCELLED, SnackBar, tetap di detail", "alur penuh: dashboard → detail trial → batalkan → …"; `subscription_detail_view_model_test` › group `cancelTrial`; `scheduling_subscription_repository_test` › "batal trial: kedua pengingat trial dibatalkan" | MTR 6.2a-9 | ✅ | |
| **5.** Jika tanggal berakhir lebih awal dari tanggal mulai, ketika saya menyimpan, maka ditolak dengan pesan validasi. *(adaptasi dari TC-23)* | `trial_resolver_test` › "tanggal berakhir sebelum tanggal mulai ditolak"; `subscription_form_view_model_test` › "tanggal berakhir sebelum tanggal mulai ditolak"; `subscription_form_screen_test` › "tanggal berakhir sebelum tanggal mulai ditolak" | AT-12 | ◐ → ✅ | Di mode tambah, rentang date picker (BR-06) sudah mencegahnya: tanggal mulai paling lambat hari ini, tanggal berakhir paling awal hari ini. Pesan validasi hanya bisa muncul untuk data lama, jadi hanya terbukti lewat test. |

## 2. Uji manual baru (AT)

Satu putaran berurutan dari instal baru. Setiap langkah melanjutkan data langkah sebelumnya,
jadi urutannya jangan diubah. AT-14 opsional dan dikerjakan di putaran terpisah.

- **Hari uji (H):** Jumat, 20 Nov 2026. Kalau uji dimulai di hari lain, geser semua tanggal
  dengan selisih yang sama. Angka total tidak berubah.
- **Reset sebelum mulai:** `adb shell pm clear $PKG` (MTR 1.3), lalu buka aplikasi.
  Pengingat bawaan di Pengaturan masih 3 hari (bawaan instal baru).
- **ID notifikasi** (MTR 1.2): `idLangganan × 10 + slot`. Setelah reset, id langganan dimulai
  dari 1 sesuai urutan tambah:

| id | Nama | Ditambah di | ID tagihan | ID trial |
|---|---|---|---|---|
| 1 | Spotify | AT-04 | 10 | — |
| 2 | Netflix | AT-04 | 20 | — |
| 3 | Xbox Game Pass | AT-04 | 30 | — |
| 4 | Domain Web | AT-04 | 40 | — |
| 5 | YouTube Premium | AT-07 | 50 | — |
| 6 | Canva | AT-11 | 60 (setelah konversi) | 61, 62 |

- **Total per langkah** (BR-01: tahunan = jumlah biaya tahunan; bulanan = tahunan ÷ 12,
  dibulatkan). Dashboard menampilkan bulanan sebagai angka besar di bawah "Rata-rata per
  bulan", dan tahunan sebagai "setara … per tahun".

| Setelah | Perubahan | Tahunan | Bulanan |
|---|---|---|---|
| AT-01 | — | Rp0 | Rp0 |
| AT-04 | Spotify 10.000 × 52 + Netflix 54.990 × 12 + Xbox 150.000 × 4 + Domain 1.200.000 | Rp2.979.880 | Rp248.323 |
| AT-06 | Netflix 54.990 → 65.000 (659.880 → 780.000) | Rp3.100.000 | Rp258.333 |
| AT-07a | + YouTube 59.000 × 12 = 708.000 | Rp3.808.000 | Rp317.333 |
| AT-07b | − Domain 1.200.000 | Rp2.608.000 | Rp217.333 |
| AT-09 | Netflix bulanan → mingguan (780.000 → 65.000 × 52 = 3.380.000) | Rp5.208.000 | Rp434.000 |
| AT-11 | + trial Canva (TRIAL tidak dihitung) | Rp5.208.000 | Rp434.000 |
| AT-13 | Canva dikonversi: + 95.000 × 12 = 1.140.000 | Rp6.348.000 | Rp529.000 |

Kolom **iOS** untuk semua AT: — (logika lintas platform; tampilan iOS sudah diuji di 6.5 dan
7.1).

| ID | AC | Langkah | Hasil yang diharapkan | iOS | Android |
|---|---|---|---|---|---|
| AT-01 | US-07 AC4 | Setelah reset, buka aplikasi di tab Dashboard. | "Rata-rata per bulan" **Rp0**, "setara **Rp0** per tahun". Di bawahnya "Belum ada langganan" dan tombol "Tambah langganan". Tidak ada pesan error, banner, atau dialog izin. | — | ✅ |
| AT-02 | US-02 AC1 | Tab Langganan › tombol tambah. Tanpa mengisi apa pun, tekan **Simpan**. | Muncul "Nama wajib diisi", "Biaya wajib diisi", "Tanggal wajib dipilih". Siklus tetap "Bulanan" tanpa pesan (punya bawaan). Form tetap terbuka. Tidak ada dialog izin. | — | ✅ |
| AT-03 | US-02 AC3 | Masih di form: isi Nama "Uji", pilih tanggal 20 Nov 2026. (a) Biaya `0`, Simpan. (b) Biaya `100000001`, Simpan. (c) Kosongkan biaya, coba ketik huruf `abc`, Simpan. Lalu tekan kembali tanpa menyimpan. | (a) "Minimal Rp1". (b) Kolom tampil `100.000.001`, pesan "Maksimal Rp100.000.000". (c) Huruf tidak masuk ke kolom; pesan "Biaya wajib diisi". Setelah kembali, daftar tetap "Belum ada langganan aktif". | — | ✅ |
| AT-04 | US-02 AC2, AC4, AC5 | Tambah 4 langganan (pengingat dibiarkan "3 hari sebelum"): **Spotify**, Rp10.000, Mingguan, tagihan 25 Nov 2026, kategori Musik. **Netflix**, Rp54.990, Bulanan, 30 Nov 2026, Tanpa Kategori. **Xbox Game Pass**, Rp150.000, Triwulanan, 15 Des 2026, Hiburan. **Domain Web**, Rp1.200.000, Tahunan, 10 Jan 2027, Produktivitas. Saat Simpan pertama memunculkan dialog izin, pilih **Allow**. | Dialog izin hanya muncul sekali (Spotify). Setiap form tertutup dan kartunya muncul di daftar tanpa chip status (ACTIVE): "Rp10.000 / minggu" · "5 hari lagi · 25 Nov 2026"; "Rp54.990 / bulan" · "10 hari lagi · 30 Nov 2026"; "Rp150.000 / 3 bulan" · "25 hari lagi · 15 Des 2026"; "Rp1.200.000 / tahun" · "51 hari lagi · 10 Jan 2027". Detail: status Aktif; Kategori Musik / Tanpa Kategori / Hiburan / Produktivitas. Semua nominal memakai "Rp" dan titik ribuan. "Lihat notifikasi terjadwal": ID 10, 20, 30, 40. | — | ✅ |
| AT-05 | US-07 AC1, AC2 | Buka tab Dashboard. | **Rp248.323**, "setara **Rp2.979.880** per tahun" (patokan: `cost_calculator_test` › "empat siklus sekaligus (patokan AT-05)"). "Langganan aktif" 4. | — | ✅ |
| AT-06 | US-05 AC1, US-07 AC3 | Langganan › Netflix › Ubah › biaya `65.000` › Simpan. Kembali ke daftar, lalu buka Dashboard. Jangan tutup aplikasi. | Detail dan daftar: "Rp65.000 / bulan". Dashboard: **Rp258.333**, "setara **Rp3.100.000** per tahun". | — | ✅ |
| AT-07 | US-07 AC3, US-05 AC2 | (a) Tambah **YouTube Premium**, Rp59.000, Bulanan, 15 Des 2026, Tanpa Kategori, pengingat 3 hari › Simpan › Dashboard. (b) Langganan › Domain Web › Hapus › konfirmasi "Hapus" › Dashboard. | (a) **Rp317.333**, "setara **Rp3.808.000** per tahun"; "Langganan aktif" 5. (b) Domain Web hilang dari daftar; **Rp217.333**, "setara **Rp2.608.000** per tahun"; ID 40 hilang dari daftar terjadwal. | — | ✅ |
| AT-08 | US-05 AC3 | Langganan › Xbox Game Pass › Hapus › dialog "Hapus langganan?" › **Batal**. Kembali ke daftar, lalu Dashboard. | Tetap di detail Xbox; Xbox masih di daftar. Total tetap **Rp217.333** / **Rp2.608.000**. ID 30 masih ada di daftar terjadwal; Android: alarm Xbox masih ada di `dumpsys` pada 12 Des 2026 09.00. | — | ✅ |
| AT-09 | US-05 AC4, US-04 AC4 | Catat entri ID 20 (Netflix). (a) Netflix › Ubah › tanggal tagihan **5 Des 2026** › Simpan, lalu cek jadwal. (b) Netflix › Ubah › Siklus **Mingguan**. Tanggal dikosongkan dan diminta pilih ulang; pilih **26 Nov 2026** › Simpan, lalu cek jadwal dan Dashboard. | (a) Tetap satu entri ID 20: "Tagihan Netflix 3 hari lagi", isi "Rp65.000 akan ditagih pada 5 Des 2026."; Android: satu alarm Netflix pada 2 Des 2026 09.00 (alarm 27 Nov hilang). (b) Tetap satu entri ID 20, isi "…pada 26 Nov 2026."; Android: satu alarm pada 23 Nov 2026 09.00. Daftar: "Rp65.000 / minggu". Dashboard: **Rp434.000**, "setara **Rp5.208.000** per tahun". | — | ✅ |
| AT-10 | US-04 AC2 | YouTube Premium › Ubah › Pengingat **7 hari sebelum** › Simpan. Cek jadwal. | Tetap satu entri ID 50 dengan judul "Tagihan YouTube Premium 7 hari lagi" dan isi "Rp59.000 akan ditagih pada 15 Des 2026."; Android: alarm pada 8 Des 2026 09.00 (bukan 12 Des). | — | ✅ |
| AT-11 | US-12 AC1 | Tambah › nyalakan **Free trial** › Nama **Canva**, Harga setelah trial Rp95.000, Siklus Bulanan, Trial mulai 20 Nov 2026 (bawaan), Trial berakhir **25 Nov 2026** › Simpan. Lihat daftar, detail, lalu Dashboard. | Daftar: chip "Trial", "Rp95.000 / bulan setelah trial", "**5 hari lagi** · trial berakhir 25 Nov 2026". Detail: status Trial, "Trial berakhir" **5 hari lagi** · 25 Nov 2026. Dashboard: "Trial terdekat" Canva; total tetap **Rp434.000** / **Rp5.208.000**. Jadwal: ID 61 "Trial Canva berakhir 2 hari lagi" (23 Nov) dan ID 62 "Trial Canva berakhir hari ini" (25 Nov). | — | ✅ |
| AT-12 | US-12 AC5 | Tambah › nyalakan Free trial. Buka date picker **Trial mulai**, coba pilih 21 Nov 2026. Tutup. Buka **Trial berakhir**, coba pilih 19 Nov 2026. Tutup form tanpa menyimpan. | Trial mulai: tanggal setelah 20 Nov 2026 tidak bisa dipilih. Trial berakhir: tanggal sebelum 20 Nov 2026 tidak bisa dipilih. Jadi tanggal berakhir tidak bisa sebelum tanggal mulai di mode tambah; pesan validasi hanya terbukti lewat test (bagian 1). Daftar tidak bertambah. | — | ✅ |
| AT-13 | US-12 AC3, US-07 AC3 | Tutup aplikasi dari recents. Atur tanggal emulator ke **26 Nov 2026** (H+6, MTR 1.4), jam berapa pun. Buka aplikasi, tunggu Dashboard tampil. Cek daftar, detail Canva, dan jadwal. Setelah selesai, nyalakan lagi "Set time automatically". | Canva tanpa chip Trial: "Rp95.000 / bulan" · "29 hari lagi · 25 Des 2026"; detail status Aktif. Dashboard: **Rp529.000**, "setara **Rp6.348.000** per tahun"; "Tidak ada free trial yang berjalan.". Jadwal: ID 61 dan 62 hilang, ID 60 "Tagihan Canva 3 hari lagi" isi "Rp95.000 akan ditagih pada 25 Des 2026." (Android: 22 Des 2026 09.00). Ikut berubah (BR-03): Spotify maju ke "6 hari lagi · 2 Des 2026" dengan ID 10 pada 29 Nov; Netflix "Hari ini · 26 Nov 2026" tanpa entri ID 20 (23 Nov sudah lewat). Notifikasi yang jadwalnya terlewati karena jam dimajukan boleh muncul; itu bukan kegagalan. | — | ✅ |
| AT-14 | US-04 AC1, US-12 AC2 | **Opsional** (= MTR OPS-5), putaran terpisah. Atur jam emulator ke 08.55 hari ini (H). Tambah langganan ACTIVE Bulanan ditagih H+3 dengan pengingat 3 hari. Tutup aplikasi dari recents, tunggu. | Notifikasi "Tagihan <nama> 3 hari lagi" berisi nominal tampil antara 09.00 dan sekitar 10.00 (inexact, `window=+1h`). Kalau tidak sempat, status AC tetap ◐ dan ditunda ke 7.4 (c). | — | Tidak dijalankan (opsional) |

Setelah AT-13, data yang sudah dikonversi tidak kembali menjadi trial walaupun jam emulator
dikembalikan. Reset (`pm clear`) sebelum uji lain.

## 3. Ringkasan hasil

| Putaran | Platform | Tanggal | Hasil |
|---|---|---|---|
| AT-01 – AT-13 | Android (emulator API 36) | 20 Nov 2026 | ✅ 13/13, semua angka total sesuai |
| AT-14 (opsional) | Android (emulator API 36) | — | Tidak dijalankan |
| 7.4 Putaran A (MTR putaran 7) | iPhone 16 Pro, iOS 27.2.1 (debug) | 8 Des 2026 | ✅ 7/7. Tombol "Buka pengaturan" iOS terbukti (7.4 (b)); sakelar Settings cocok dengan status izin (7.4 (d)) |
| 7.4 Putaran B (MTR putaran 8, B1–B6) | iPhone 16 Pro, iOS 27.2.1 (release) | 8–9 Des 2026 | ✅ 6/6. Tiga pengingat sungguhan tampil 9 Des 2026 pukul 09.00 (7.4 (c)); mengetuk notifikasi membuka aplikasi dari keadaan tertutup |
| 7.4 Putaran B (MTR putaran 8, B7–B9) | iPhone 16 Pro, iOS 27.2.1 (release) | 9–10 Des 2026 | ✅ 4/4. B7, B7a, B8: banner muncul dan hilang sendiri saat kembali dari Settings, tanpa aplikasi dimulai ulang. B9: notifikasi Tes BR07 tampil 10 Des 2026 sekitar pukul 09.00 (penjadwalan ulang setelah izin dinyalakan) |

**Status matriks setelah 7.4 Putaran B (B9):** ✅ 23 · ◐ 0 · ✗ 0 (dari 23 AC).
- US-04 AC1 dan US-12 AC2: ✅ notifikasi sungguhan pukul 09.00 di iPhone asli, 9 Des 2026.
- US-04 AC5: ✅ tombol dan banner yang diperbarui sendiri saat kembali dari Settings terbukti
  di iPhone asli (B7, B8); penjadwalan ulang setelah izin dinyalakan terbukti lewat notifikasi
  Tes BR07, 10 Des 2026 sekitar pukul 09.00 (B9).

**Alarm `dumpsys`** (semua pukul 09.00, sesuai hasil yang diharapkan):

- Setelah AT-10: 22 Nov (Spotify, ID 10), 23 Nov (Netflix, ID 20), 8 Des (YouTube Premium,
  ID 50), 12 Des (Xbox Game Pass, ID 30).
- Setelah AT-13 (tanggal emulator 26 Nov 2026): 29 Nov (Spotify setelah roll-forward), 8 Des,
  12 Des, 22 Des (Canva setelah konversi, ID 60). Alarm Netflix dan trial Canva tidak ada lagi.

**Temuan:** tidak ada. Semua AT lulus sesuai dokumen, tanpa perubahan kode.

**Tindak lanjut di luar 7.3:**

- US-04 AC1 dan US-12 AC2: notifikasi sungguhan pukul 09.00 → tugas 7.4 (c). Selesai 9 Des
  2026: ✅ di iPhone asli (build release).
- US-04 AC5, tombol "Buka pengaturan" di iOS → tugas 7.4 (b). Selesai 8 Des 2026: ✅ di
  iPhone asli. Banner yang diperbarui saat kembali dari Settings (BR-07): ✅ build release,
  9 Des 2026 (B7, B8); penjadwalan ulang: ✅ 10 Des 2026 (B9).
- US-07 AC3, pembatalan langganan ACTIVE → R2.3 (US-06).

## 4. US-01 — Daftar dan masuk (tugas B.2.9, tahap 2)

US-01 dikerjakan di tahap 2 bersama backend `substrack-api`, jadi tidak termasuk hitungan
23 AC di atas. Teks AC di `docs/requirements.md` berupa satu kalimat; di sini dipecah menjadi
tiga AC. Baris P1–P3 bukan AC, melainkan pelengkap yang diminta roadmap B.2.9 (sesi bertahan,
401, server mati).

- **Bukti manual:** `docs/manual_test_auth.md` (disingkat MTA), di emulator Android dan iOS
  Simulator. iPhone asli lewat hotspot: bagian 4 dokumen itu, setelah 7.4 ditutup.
- **Bukti server:** validasi register, email ganda, dan password salah juga diuji di
  `substrack-api` (B.1.3, B.1.4). Kolom di bawah hanya mencantumkan test aplikasi.
- **Bukti alur utuh:** `app_router_test` › "alur US-01 utuh: daftar → Dashboard → keluar →
  email ganda ditolak → password salah tetap di Masuk → masuk" membuktikan AC1–AC3 berurutan
  dalam satu aplikasi (dengan repository palsu).

| AC | Bukti otomatis | Bukti manual | Status | Catatan |
|---|---|---|---|---|
| **1.** Password minimal 8 karakter. | `auth_validators_test` › "7 karakter ditolak, 8 dan 64 diterima, 65 ditolak"; `register_screen_test` › "password 7 karakter ditolak di HP"; `register_view_model_test` › "400 dengan pesan per kolom → di bawah kolomnya"; `app_router_test` › "alur US-01 utuh …" | MTA-03 | ◐ → ✅ | Berlaku saat daftar. Saat masuk panjang password tidak dicek (sama seperti server). Batas 64 karakter dan 72 byte ikut aturan server. |
| **2.** Email ganda ditolak dengan pesan "Email sudah digunakan". | `remote_auth_repository_test` › "409 EMAIL_TAKEN → EmailTaken"; `register_view_model_test` › "email sudah dipakai → "Email sudah digunakan" di kolom email, …"; `register_screen_test` › "email sudah dipakai → pesan di bawah kolom email, isian tetap, …"; `app_router_test` › "alur US-01 utuh …" | MTA-08 | ◐ → ✅ | Pesan diambil dari `detail` server (409). |
| **3.** Password salah menampilkan pesan dan tetap di layar login. | `remote_auth_repository_test` › "401 INVALID_CREDENTIALS → InvalidCredentials, bukan SessionExpired …"; `login_view_model_test` › "password salah → pesan di atas tombol, sesi tetap kosong"; `login_screen_test` › "password salah → pesan, password dikosongkan, email tetap"; `session_expiry_test` › "password salah setelah sesi berakhir …"; `app_router_test` › "alur US-01 utuh …" | MTA-09 | ◐ → ✅ | 401 `INVALID_CREDENTIALS` dibedakan dari 401 `UNAUTHORIZED` lewat `code`. |
| P1. Daftar langsung masuk; sesi bertahan saat aplikasi ditutup; keluar kembali ke layar Masuk. | `register_screen_test` › "daftar berhasil → Dashboard, sesi tercatat" (termasuk petunjuk 7.5b); `app_router_test` › "instal bersih (belum masuk) → layar Masuk …", "sudah masuk: selama sesi dibaca tampil LoadingView, …", "keluar → layar Masuk; …", "pengguna lama dengan data di HP: …"; `secure_token_storage_test` › group "penanda instal ulang"; `settings_screen_test` › group "bagian Akun (B.2.7)" | MTA-01, 04–07, 10, 13, 14 | ◐ → ✅ | Keychain/Keystore asli dan penanda instal ulang di Simulator hanya terbukti manual. |
| P2. Token ditolak server (401) → keluar dengan pemberitahuan. | `auth_interceptor_test` › group "401 UNAUTHORIZED"; `session_expiry_test` › group "GET /auth/me saat start", group "layar" | MTA-11 | ◐ → ✅ | |
| P3. Server mati: data lokal tetap jalan, pesan tanpa crash. | `remote_auth_repository_test` › "koneksi ditolak → ServerUnreachable", "batas waktu habis → ServerUnreachable"; `login_screen_test` › "server mati → pesan, isian tidak hilang"; `register_screen_test` › "server mati → pesan di atas tombol, …"; `session_expiry_test` › "server mati → tetap masuk, …", "server mati saat dibuka → Dashboard (K4)" | MTA-12 | ◐ → ✅ | Belum pernah masuk + server mati = tidak bisa masuk (K2, diterima). |

Kolom **Status**: sebelum MTA → setelah MTA. **Status US-01 setelah MTA (9 Des 2026):** ✅ 3 dari 3 AC; pelengkap P1–P3 ✅.

| Putaran | Platform | Tanggal | Hasil |
|---|---|---|---|
| MTA-01 – MTA-13 | Android (emulator) | 9 Des 2026 | ✅ 13/13 |
| MTA-01 – MTA-14 | iOS Simulator (iPhone 16, iOS 18.6) | 9 Des 2026 | ✅ 14/14 |
| MTA bagian 4 | iPhone asli (hotspot) | | Menunggu 7.4 ditutup |

## 5. SY — Sinkronisasi langganan (tugas B.3.7, tahap 2)

Kriteria SY-1 … SY-16 dikutip ringkas dari `docs/requirements.md` bagian 3. Bukti manual:
`docs/manual_test_sync.md` (disingkat MTS), dua perangkat di akun yang sama (A = emulator
Android, B = iOS Simulator). SY-15 di HP asli: MTS bagian 4 (B.3.H, lulus 11 Des 2026).

- **Bukti alur utuh:** `subscription_sync_two_devices_test` (B.3.4) dan
  `subscription_sync_end_to_end_test` (B.3.7) memakai dua "perangkat" (dua container dengan
  database dan pengingat masing-masing) dan satu server palsu; `app_router_test` › "pengguna
  lama dengan data di HP: …" menjalankan aplikasi utuh dari data lama sampai Keluar dan masuk
  lagi.
- **Server palsu:** `test/fakes/fake_subscription_server.dart` menerapkan aturan validasi
  `substrack-api` (`subscription_server_rules.dart`, salinan dari commit `8a3779d`).
- Kolom **Jenis bukti**: *otomatis + manual*; *hanya otomatis* (waktunya tidak bisa diatur dari
  layar); *manual wajib* untuk bagian yang tidak bisa dibuktikan test (HP asli, gaya dialog
  sungguhan, jaringan dan jam sungguhan).
- Kolom **Status**: sebelum MTS → setelah MTS (diisi setelah putaran MTS).

| SY | Kriteria (ringkas) | Bukti otomatis | MTS | Jenis bukti | Status |
|---|---|---|---|---|---|
| **SY-1** | Server mati/offline: tambah, ubah, hapus tersimpan tanpa error, terkirim saat sinkron berikutnya berhasil | `subscription_sync_end_to_end_test` › "SY-1 + SY-4: perubahan saat offline di A …"; `subscription_sync_service_test` › "201: remoteId, version 0, synced; …(SY-1)", "offline (koneksi ditolak): penanda dilepas, … (SY-1)"; `local_subscription_repository_sync_test` › group `add`, `update`, `delete` | MTS-04 | otomatis + manual | ◐ → ✅ |
| **SY-2** | Data sebelum masuk (termasuk tahap 1) diunggah dan digabung; "N langganan di HP ini disimpan ke akunmu." sekali | `sync_trigger_test` › group "unggah pertama (SY-2)"; `subscription_sync_uploaded_test` (seluruh file); `app_sync_notices_test` › "unggah pertama (SY-2): satu kali"; `guarded_sign_in_test` › "7.4.5: belum ada last_user_id (data tahap 1) → …"; `app_router_test` › "pengguna lama dengan data di HP: …" | MTS-01, MTS-02 | otomatis + manual | ◐ → ✅ |
| **SY-3** | Pengiriman langganan baru terputus setelah server menyimpan → tidak ganda | `subscription_sync_service_test` › "jawaban hilang lalu dikirim ulang: server tidak membuat duplikat (SY-3)"; `subscription_sync_end_to_end_test` › "SY-3: jawaban POST di A hilang …" | — | **hanya otomatis** (uji live B.3.2: POST ulang `clientRef` sama → 200, `id` sama) | ◐ → ✅ |
| **SY-4** | Perubahan di A tampil di B (dibuka, resume, "Sinkronkan sekarang"); pengingat B dijadwalkan ulang | `subscription_sync_two_devices_test` › "tambah, ubah, lalu hapus di satu perangkat tampil di perangkat lain (SY-4)"; `subscription_sync_end_to_end_test` › "SY-1 + SY-4: …"; `subscription_sync_pull_test` › group "perubahan dari perangkat lain (SY-4)"; `sync_status_view_model_test` › "tombol menarik langganan dari server (SY-4)"; `auto_sync_provider_test` › "saat dibuka dan sudah masuk: …"; `sync_trigger_test` › group "resume paling sering sekali per menit" | MTS-02, MTS-03 | otomatis + **manual wajib** untuk resume dan debounce dengan jam dan jaringan sungguhan | ◐ → ✅ |
| **SY-5** | Dua HP memajukan tanggal/konversi trial yang sama → isi sama, tanpa pemberitahuan konflik | `subscription_sync_two_devices_test` › "rutinitas harian di kedua HP: isi sama dan tanpa pemberitahuan konflik (SY-5)"; `subscription_sync_service_test` › "409 isi sama: ambil version server, synced, tanpa pemberitahuan (SY-5)"; `subscription_sync_pull_test` › group "data server yang basi: rutinitas harian (K2)" | MTS-05 | otomatis + manual | ◐ → ✅ |
| **SY-6** | Diubah berbeda di dua HP → isi server dipakai, "<nama> diperbarui dari perangkat lain." | `subscription_sync_end_to_end_test` › "SY-6: diubah berbeda di dua HP …"; `subscription_sync_service_test` › "409 isi beda: isi server menang, pemberitahuan, satu PUT saja (SY-6)"; `app_sync_notices_test` › ""… diperbarui/dihapus dari perangkat lain" tampil di tab Langganan, bergantian", "tombol "Sinkronkan sekarang": pemberitahuan dari putaran itu tetap tampil, lalu "Sinkronisasi selesai." (SY-6)" (temuan MTS-06) | MTS-06 | otomatis + manual | ◐ → ✅ |
| **SY-7** | Dihapus di perangkat lain → terhapus beserta pengingat, juga bila sedang diubah; "<nama> sudah dihapus di perangkat lain." | `subscription_sync_end_to_end_test` › "SY-7: dihapus di A saat diubah di B …"; `subscription_sync_service_test` › "404: dihapus di perangkat lain → baris dan pengingat dihapus, walaupun sedang diubah (SY-7)"; `subscription_sync_pull_test` › "hapus: baris dan pengingatnya hilang, langganan lain tetap" | MTS-07 | otomatis + manual | ◐ → ✅ |
| **SY-8** | Satu langganan ditolak → yang lain terkirim, Akun menampilkan jumlah gagal, tidak dikirim lagi sampai diubah | `subscription_sync_service_test` › group "400 VALIDATION (SY-8)"; `subscription_sync_end_to_end_test` › "SY-8: satu langganan ditolak server di A …"; `sync_status_view_model_test` › "langganan yang ditolak server dihitung gagal (SY-8)"; `sync_status_tile_test` › "langganan yang ditolak server: jumlah gagal berwarna error …" | MTS-08 | otomatis + manual | ◐ → ✅ |
| **SY-9** | Menyimpan saat sinkronisasi berjalan → tidak tertimpa, terkirim di putaran berikutnya | `subscription_sync_pull_concurrency_test` (seluruh file, termasuk "ubah saat GET berjalan: … (SY-9)"); `subscription_sync_concurrency_test` › "diubah selama POST: … (SY-9)", "diubah selama PUT: …" | — | **hanya otomatis** (waktu tidak bisa diatur dari layar) | ◐ → ✅ |
| **SY-10** | Sinkronisasi otomatis gagal → tanpa pesan; "Sinkronkan sekarang" → "Server tidak dapat dihubungi…"; Akun menampilkan jumlah belum terkirim dan waktu terakhir | `sync_status_view_model_test` › group `syncNowMessage`, "tombol saat offline: pesan B.2, jumlah dan waktu tetap (SY-10)"; `sync_status_tile_test` › "server mati: jumlah belum terkirim tampil; …"; `auto_sync_provider_test` (pemicu otomatis tanpa pesan) | MTS-04 | otomatis + manual | ◐ → ✅ |
| **SY-11** | Semua terkirim → Keluar menghapus langganan dan pengingat; masuk lagi data kembali | `sign_out_view_model_test` › group "SY-11: semua perubahan terkirim"; `local_account_data_test` › group "erase (SY-11)"; `app_router_test` › "pengguna lama dengan data di HP: …" | MTS-09 | otomatis + manual | ◐ → ✅ |
| **SY-12** | Ada yang belum terkirim + server mati → peringatan dengan jumlah, Batal disorot; Batal utuh, "Keluar dan hapus" seperti SY-11 | `sign_out_view_model_test` › group "SY-12: masih ada perubahan belum terkirim"; `sign_out_dialogs_test` (Android dan iOS); `adaptive_dialog_action_default_test` | MTS-10 | otomatis + **manual wajib** untuk gaya dialog iOS sungguhan | ◐ → ✅ |
| **SY-13** | 401 → data, antrean, pengingat tetap; masuk lagi akun sama → terkirim | `session_expiry_account_switch_test` › "SY-13: 401 menyimpan data, antrean, dan pengingat; …"; `guarded_sign_in_test` › "SY-13: akun yang sama → tanpa dialog, …"; `subscription_sync_service_test` › "401: putaran berhenti, antrean utuh, token dilaporkan (SY-13)"; `session_expiry_test` › "data langganan di HP tidak dihapus (K3)" | MTS-11 | otomatis + **manual wajib** untuk token di Keystore/Keychain sungguhan | ◐ → ✅ |
| **SY-14** | Setelah 401 akun lain masuk → data lama dihapus sebelum sinkron pertama (dengan peringatan bila ada yang belum terkirim), tidak pernah terunggah | `guarded_sign_in_test` › "SY-14: akun lain, semua sudah terkirim → …", "SY-14: akun lain dengan perubahan belum terkirim → …", "selama dialog terbuka, pemicu apa pun tidak mengirim apa pun …"; `session_expiry_account_switch_test` › "SY-14: setelah 401 akun lain masuk → …"; `local_account_data_test` › group "checkSignIn (SY-14)"; `account_switch_dialog_test` | MTS-12 | otomatis + manual | ◐ → ✅ |
| **SY-15** | Data versi sebelum B.3 → setelah versi B.3 dibuka, langganan dan pengingat utuh | `migration_test` › group "v1 → v2 dengan data (SY-15)", "database v1 kosong juga bermigrasi", "gagal di tengah …"; `local_subscription_repository_sync_test` › "rescheduleAll tidak menjadwalkan tombstone (BR-11)" | MTS-01; MTS bagian 4 (B.3.H) | otomatis + **manual wajib** (build tahap 1 sungguhan; HP asli di B.3.H) | ◐ → ✅ (Simulator/emulator 10 Des 2026; iPhone 16 Pro iOS 27.2.1 11 Des 2026) |
| **SY-16** | Database server dikosongkan → baris tersinkron terhapus beserta pengingat, yang belum terkirim bertahan dan diunggah ulang (disengaja) | `subscription_sync_two_devices_test` › "server dikosongkan: baris tersinkron hilang di kedua HP, …(SY-16)"; `subscription_sync_pull_test` › group "daftar server kosong (SY-16)", group "jawaban rusak atau sebagian tidak menghapus apa pun (SY-16)" | MTS-13 | otomatis + manual | ◐ → ✅ |

**Status SY setelah MTS (10 Des 2026):** ✅ 16 dari 16 di emulator Android dan iOS Simulator (MTS-01 … MTS-13, `manual_test_sync.md` bagian 3). SY-3 dan SY-9 ✅ berdasarkan test otomatis. SY-6 dan SY-7 lewat tombol "Sinkronkan sekarang" lulus setelah perbaikan temuan MTS-06. SY-15 juga lulus di iPhone asli (iPhone 16 Pro, iOS 27.2.1, lewat hotspot, sesi B.3.H 11 Des 2026: build tahap 1 → build B.3 tanpa menghapus aplikasi, 5 langganan demo utuh dan terunggah sekali). Tidak ada SY yang tertunda.

**Batasan yang diketahui (bukan cacat SY, architecture.md 7.4.6 dan 7.4.7):**

1. Database server yang **dibuat ulang** (`DROP`, `TRUNCATE`, database baru) setelah ada data
   tidak didukung: `id` langganan dan akun mulai lagi dari 1, sehingga PUT/DELETE dari antrean
   lama bisa mengenai langganan lain dan `last_user_id`/token lama bisa cocok dengan akun baru.
   Aturan operasional: hapus data hanya dengan `DELETE`.
2. Perangkat yang Keluar saat masih memakai build B.3.5 (data tetap, tanpa `last_user_id`)
   memperlakukan datanya sebagai data tahap 1 dan mengunggahnya ke akun yang pertama masuk.
   Hanya mungkin di emulator/Simulator uji; iPhone asli tidak pernah memakai build B.3.x.

## 6. US-17 — Profil (tugas P.1.6)

Kriteria PR-1 … PR-9 dikutip ringkas dari `docs/requirements.md` US-17. Bukti manual:
`docs/manual_test_profile.md` (disingkat MTP) dan uji manual tiap subtugas yang tercatat di
`docs/progress.md` (P.1.1 … P.1.5, F.1; disingkat "P.1.4 M6" dan seterusnya). Test backend ada
di repo `substrack-api` (`src/test/java/.../auth/`), dijalankan dengan `./mvnw test`.

- **Bukti alur utuh:** `profile_two_devices_test` (P.1.6) memakai dua "perangkat" (dua
  container dengan database dan penyimpanan token masing-masing) dan satu server palsu yang
  menerapkan aturan profil `substrack-api`: ganti password mencabut semua token yang terbit
  sebelumnya, ganti email tidak. Semua lapisan aplikasi asli (ViewModel Profil,
  `LoginViewModel` + `GuardedSignIn`, `SignOutViewModel`, `AuthSessionNotifier`,
  `RemoteAuthRepository`, `AuthInterceptor`, `SubscriptionSyncService`).
- **Uji mutasi P.1.6** (semua dikembalikan; `lib/` tidak berubah): `changeEmail` tidak
  menyimpan email baru → PR-5 gagal; `GET /auth/me` saat dibuka tidak memperbarui sesi → PR-5
  gagal; penjaga ganti akun menganggap akun yang sama sebagai akun lain → PR-7 gagal; ganti
  password tanpa `profileUpdated` → PR-7 gagal; 401 menghapus data di HP (melanggar SY-13) →
  PR-7 gagal; server palsu tidak mencabut token → PR-7 gagal. Test widget PR-9 layar Email:
  kolom password dikosongkan saat gagal → gagal; pesan form tidak ditampilkan → gagal.
- Kolom **Jenis bukti**: *otomatis + manual*; *hanya otomatis* (tidak bisa dibuat terjadi
  dari layar dengan andal, atau sudah lolos uji mutasi dan diputuskan cukup); *manual wajib*
  (iPhone asli).

| PR | Kriteria (ringkas) | Bukti otomatis (aplikasi) | Bukti backend | Manual | Jenis bukti | Status |
|---|---|---|---|---|---|---|
| **PR-1** | Ketuk kartu akun → Profil berisi nama atau "Belum diisi" dan email | `profile_screen_test` › "PR-1: nama belum diisi …", "PR-1: nama terisi …"; `account_card_test` › group "isi kartu", "aplikasi asli: ketuk kartu → Profil, tab bawah tetap …"; `settings_layout_test` › "urutan: kartu akun, …"; `profile_flow_test` › "Pengaturan → ketuk kartu akun → Profil …" | `DisplayNameResponseTest` | MTP-01; P.1.4 M1; P.1.5 M1–M2 | otomatis + manual | ✅ |
| **PR-2** | Nama 1–50 tampil di kartu (juga di perangkat lain setelah dibuka ulang); kosong = dihapus; > 50 atau baris baru ditolak di bawah kolom | `edit_display_name_view_model_test` › "PR-2: …" (3 test); `edit_display_name_screen_test` › "PR-2: …" (2 test); `profile_validators_test` › group "validateDisplayName (PR-2)"; `account_card_test` › "nama diubah lalu dihapus → kartu langsung mengikuti"; `remote_auth_repository_profile_test` › "fetchProfile: nama baru …", "fetchProfile: nama dihapus di perangkat lain …" | `UpdateDisplayNameTest` (seluruh kelas); `SchemaCheckConstraintTest` (CHECK `display_name`) | MTP-02; P.1.4 M2, M6 | otomatis + manual | ✅ |
| **PR-3** | Password saat ini kosong/salah → pesan di bawah kolomnya, tidak ada yang berubah | `change_email_view_model_test` › "PR-3: …" (2 test); `change_password_view_model_test` › "PR-3: …" (2 test); `change_email_screen_test` › "PR-3: …" (2 test); `change_password_screen_test` › "PR-3: …"; `profile_validators_test` › group "validateCurrentPassword (PR-3)"; `remote_auth_repository_profile_test` › "400 password saat ini salah → ValidationFailed …" | `ChangeEmailTest` › `passwordSaatIniSalahDitolak400`, `passwordSaatIniKosongDitolak`, `passwordSaatIni73ByteDianggapSalahBukan500`; `ChangePasswordTest` (tiga padanannya) | MTP-03; P.1.4 M3, M4 | otomatis + manual | ✅ |
| **PR-4** | Email dipakai akun lain → "Email sudah digunakan" (409), email tidak berubah; email sendiri tidak ditolak | `change_email_view_model_test` › "PR-4 …" (2 test); `change_email_screen_test` › "PR-4: email sudah dipakai …"; `remote_auth_repository_profile_test` › "409 EMAIL_TAKEN → EmailTaken (PR-4) …" | `ChangeEmailTest` › `emailDipakaiAkunLainDitolak409`, `emailDipakaiAkunLainBedaHurufDitolak409`, `emailSamaDenganSekarangDiterimaTanpaPerubahan`, `passwordSalahDanEmailDipakaiDijawab400Bukan409`; `ChangeEmailRaceTest` | MTP-04; P.1.4 M3 | otomatis + manual | ✅ |
| **PR-5** | Setelah ganti email: keluar–masuk hanya email baru diterima; data tetap, tanpa dialog ganti akun | `profile_two_devices_test` › "PR-5: A mengganti email → B tetap masuk dan melihat email baru …"; `change_email_view_model_test` › "berhasil → sesi berisi email baru, token sama …" | `ChangeEmailTest` › `masukHanyaDenganEmailBaru`, `gantiEmailTidakMencabutToken` | MTP-07; P.1.4 M8 | otomatis + manual | ✅ |
| **PR-6** | Password baru 8–64 karakter/72 byte dan beda dari lama, pesan di bawah kolom password baru; berhasil → hanya password baru diterima | `change_password_view_model_test` › "PR-6: sama dengan password lama …"; `change_password_screen_test` › "PR-6: password baru 7 karakter …"; `remote_auth_repository_profile_test` › "400 password baru tidak sah …"; `profile_two_devices_test` › "PR-7 …" (password lama ditolak saat masuk) | `ChangePasswordTest` › `passwordBaruTidakSahDitolakDenganPesanRegister`, `passwordBaruDiBatasAturanDiterima`, `passwordBaruSamaDenganLamaDitolak`, `masukHanyaDenganPasswordBaru` | MTP-05; P.1.4 M4 | otomatis + manual | ✅ |
| **PR-7** | Ganti password di A → B keluar dengan "Sesi tidak valid…" pada request berikutnya; perubahan B tetap dan terkirim setelah masuk dengan password baru | `profile_two_devices_test` › "PR-7: A mengganti password → B keluar dengan pemberitahuan …"; `session_expiry_test` › "401 UNAUTHORIZED → keluar …", "data langganan di HP tidak dihapus (K3)" | `ChangePasswordTest` › `tokenLamaDitolak401SetelahPasswordDiganti`, `tokenLamaDitolak401DiEndpointProfil`, `tokenAkunLainTetapSah`; `TokenRevocationTest` | MTP-08; P.1.4 M6 | otomatis + manual | ✅ |
| **PR-8** | A yang mengganti tetap masuk tanpa pemberitahuan, juga bila sinkron sedang berjalan | `change_password_sync_pause_test` (seluruh file, termasuk kontrol tanpa tahanan); `change_password_view_model_test` › "PR-8: berhasil …", "sinkronisasi ditahan selama request berjalan"; `auth_session_profile_updated_test` › "ganti password berhasil → tetap masuk …"; `change_password_screen_test` › "PR-8: …"; `profile_two_devices_test` › "PR-7 …" (A tetap masuk) | `ChangePasswordTest` › `berhasilMengembalikanTokenBaru`, `tokenBaruDiterima`, `iatTokenBaruSamaDenganPasswordChangedAt` | MTP-08; P.1.4 M6 | otomatis + manual; "saat sinkron berjalan" (R6) **hanya otomatis** | ✅ |
| **PR-9** | Server mati → "Server tidak dapat dihubungi…", isian tidak hilang | VM ketiga layar › "PR-9 …"; `edit_display_name_screen_test` › "PR-9: server mati …"; `change_email_screen_test` › "PR-9: server mati → pesan di atas tombol, kedua isian tetap, bisa dikirim lagi" (P.1.6); `change_password_screen_test` › "PR-9 + K2 …" | — | MTP-06; P.1.4 M5; P.1.5 M5 | otomatis + manual | ✅ |

Keputusan dan risiko yang dijaga test:

| Keputusan/risiko | Bukti otomatis | Manual | Jenis bukti |
|---|---|---|---|
| **K2 (P.1.1)** password pernah diganti + token tanpa `iat` → 401; Spring mengisi `iat = exp − 1 detik` bila hanya `exp` ada, jadi aturan ini berlaku untuk token tanpa `iat` dan tanpa `exp` | `TokenRevocationTest` › `tokenTanpaIatDanTanpaExpDitolakBilaPasswordPernahDiganti`, `tokenTanpaIatTetapiDenganExpDiberiIatOlehSpring`, `tokenTanpaIatDiterimaBilaPasswordBelumPernahDiganti`; `CurrentUserTokenDicabutTest` › `tanpaIatDicabutBilaPasswordPernahDiganti` | — (butuh token buatan dengan kunci server) | hanya otomatis |
| K1 (P.1.1) perbandingan per detik; token di detik yang sama lolos | `TokenRevocationTest` › `tokenTerbitDiDetikYangSamaDiterima`, `passwordChangedAtBermilidetikDibandingkanPerDetik`; `CurrentUserTokenDicabutTest` | — | hanya otomatis |
| **K2 (P.1.4)** ganti password gagal karena server tidak terjangkau atau sesi baru gagal disimpan → "Tidak dapat memastikan password sudah diganti…" | `change_password_view_model_test` › "PR-9 + K2 …", "K2: sesi baru gagal disimpan …", "5xx → pesan server biasa, tanpa kalimat ragu"; `change_password_screen_test` › "PR-9 + K2 …"; `change_password_sync_pause_test` › "jawaban hilang setelah server menyimpan …" | MTP-06; P.1.4 M5 | otomatis + manual (jawaban hilang: hanya otomatis) |
| **K2 (F.1)** Masuk ↔ Daftar tanpa animasi | `page_transition_test` › "Masuk → Daftar → Masuk tanpa animasi push" | F.1 T1–T11 | otomatis + manual |
| **R1** `password_changed_at` NULL → token lama sah (akun demo) | `TokenRevocationTest` › `tokenTetapSahBilaPasswordChangedAtNull`; `CurrentUserTokenDicabutTest` › `belumPernahGantiPasswordTidakPernahDicabut` | P.1.1: iPhone build B.3 tetap masuk setelah V3 | otomatis + manual |
| R3 email sendiri tidak 409 | `ChangeEmailTest` › `emailSamaDenganSekarangDiterimaTanpaPerubahan` | — (aplikasi tidak mengirim email yang sama: Simpan nonaktif, MTP-04 (b)) | hanya otomatis |
| **R4** sesi format lama terbaca | `secure_token_storage_display_name_test` › group "sesi format lama tetap terbaca (R4)" | P.1.3 pasang-di-atas (emulator + Simulator); P.1.H H-2 | otomatis + manual; **iPhone asli: P.1.H** |
| **R6** HP yang mengganti password tidak ikut keluar karena sinkron memakai token lama | `change_password_sync_pause_test` (uji mutasi P.1.4: `pause()` dihapus → dua test PR-8 gagal) | P.1.4 M7 tidak bisa memicu balapan | **hanya otomatis** (diputuskan cukup, P.1.6) |
| K6 dua kolom + tombol mata | `change_password_screen_test` › "K6: …" (2 test) | MTP-05 | otomatis + manual |
| P9, D1–D3 tata letak final; Keluar terakhir; tanpa Premium (sampai P.2; sejak P.2 baris Premium di antara kartu akun dan Sinkronisasi, lihat bagian 7) | `settings_layout_test` (seluruh file); `account_card_test` | P.1.5 M1–M8; H-4 | otomatis + manual |
| Pembaca layar kartu akun | `account_card_test` › group "pembaca layar" (uji mutasi P.1.5: tanpa `ExcludeSemantics` → gagal) | P.1.5 M9 dilewati | **hanya otomatis** (diputuskan cukup, P.1.6) |
| F.1 geser-balik iOS | `ios_back_swipe_test` (Profil, layar Nama, detail, geser dari tengah); `page_transition_test` | F.1 Simulator (mouse); MTP-09; P.1.H H-5 … H-10 (jari) | otomatis + manual; **jari di iPhone asli: P.1.H** |

**Status PR setelah P.1.6 (11 Des 2026):** ✅ 9 dari 9 dengan bukti otomatis di aplikasi dan
backend, dan uji manual subtugas P.1.4/P.1.5 di emulator Android dan iOS Simulator. MTP tidak
diulang: dicocokkan dengan uji P.1.4/P.1.5/F.1 (`manual_test_profile.md` bagian 3); tiga
sub-langkah yang belum pernah diuji (MTP-04 (b), tombol mata MTP-05, geser-balik layar Email
dan Ubah password MTP-09) lulus di putaran susulan S-0 … S-4 (12 Des 2026). P.1.H (iPhone
asli) lulus 12 Des 2026 (`manual_test_profile.md` bagian 4); notifikasi pengingat 14 Des masih
ditunggu sebagai bukti akhir pengingat setelah pemasangan.

**Batasan yang diketahui (bukan cacat PR, architecture.md 7.5.4 dan 7.5.6):**

1. Token yang terbit di detik yang sama tepat sebelum ganti password masih lolos (ketelitian
   `iat` satu detik, K1 P.1.1).
2. Bila jawaban ganti password hilang setelah server menyimpan, HP ini memegang token yang
   sudah dicabut: request berikutnya 401, keluar dengan pemberitahuan, data tetap; masuk lagi
   dengan password baru (K2 P.1.4 memberi tahu pengguna).
3. Tidak ada batas percobaan password saat ini (R7); butuh token sah dan BCrypt lambat.
4. Layar ubah Profil (dan form langganan) tertutup tanpa konfirmasi lewat geser-balik
   (BL-APP-1).

## 7. Prototipe Premium (tugas P.2)

Kebutuhan: `requirements.md` bagian 6 (prototipe UI Upgrade ke Premium). Langkah manual:
`docs/manual_test_premium.md`.

| Kebutuhan | Bukti otomatis | Manual | Jenis bukti |
|---|---|---|---|
| Baris "SubsTrack Premium" di antara kartu akun dan Sinkronisasi, tanpa "Segera hadir" | `settings_layout_test` › "baris Premium tepat di antara kartu akun dan Sinkronisasi …", "urutan: kartu akun, Premium, …"; `premium_tile_test` › "judul …", "belum masuk …" | MPR-01 | otomatis + manual |
| Baris membuka halaman Upgrade; beranimasi; geser-balik iOS | `premium_tile_test` › "aplikasi asli: ketuk baris → halaman Premium …"; `page_transition_test` › "membuka Premium beranimasi"; `ios_back_swipe_test` › "Premium: geser dari tepi kiri …" | MPR-02, MPR-07 | otomatis + manual |
| Daftar keunggulan, keterangan Gratis (hanya informasi), harga Rp12.900/bulan dan Rp99.000/tahun | `premium_screen_test` › "isi: …", "pilih Tahunan …", "harga contoh dalam rupiah int …" | MPR-03 | otomatis + manual |
| "Upgrade" → dialog "Pembayaran tidak tersedia di versi demo", tanpa pembayaran, status akun tetap | `premium_screen_test` › "Upgrade → dialog demo; Mengerti → …"; `premium_demo_dialog_test` (Material di Android, Cupertino di iOS) | MPR-04 … MPR-06, MPR-08 | otomatis + manual |
| Pembaca layar | `premium_tile_test` › "pembaca layar …"; `premium_screen_test` › "pembaca layar …"; `premium_demo_dialog_test` › "pembaca layar …"; `accessibility_test` skenario "Premium" dan "Dialog Premium demo" | MPR-09 (opsional) | otomatis (+ manual opsional) |
| Ukuran huruf besar dan mode gelap | `text_scale_test` dan `accessibility_test` skenario "Premium" dan "Dialog Premium demo" (Android dan iOS) | MPR-10, MPR-11 | otomatis + manual |
| Keluar tetap utuh di atas tab bawah setelah baris Premium mendorongnya ke bawah | `premium_tile_test` › "layar 600 dp: setelah digulir, Keluar di atas tab bawah …" | MPR-01 | otomatis + manual |

Uji mutasi (P.2): baris Premium dihapus dari Pengaturan → 24 test gagal; "Upgrade" tidak
membuka dialog → 2 test `premium_screen_test` dan 12 skenario "Dialog Premium demo" gagal; rute
Premium memakai `_instantPage` → test transisi dan geser-balik gagal; dialog non-adaptif →
3 test iOS gagal; harga tahunan diubah → 5 test gagal; petunjuk pembaca layar dihapus → 2 test
gagal; ikon keunggulan diberi label → 2 test gagal; isi tab di bawah tab bawah tanpa padding
→ test layar 600 dp gagal di kedua platform.
