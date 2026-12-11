# Kebutuhan — Subscription Tracker (Mobile)

Sumber: proposal AFL 1 (`docs/source/AFL_1.pdf`). Aturan bisnis tambahan diadaptasi dari
rancangan dan kasus uji proyek Software Engineering Team 5 (`docs/source/laporan_akhir_web.pdf`);
hanya desain dan aturan yang dipakai, bukan kode atau teknologinya. Kedua PDF itu dokumen lokal
dan tidak dipublikasikan di repo karena memuat data pribadi.

## 1. Tujuan

Pengguna mencatat semua langganan dan free trial di satu tempat, menerima pengingat sebelum
tagihan atau akhir trial, dan melihat total pengeluaran bulanan dan tahunan.
Aplikasi tidak terhubung ke bank, email, atau penyedia layanan; semua data diisi pengguna.

## 2. Tahap rilis

| Tahap | Isi | Catatan |
| --- | --- | --- |
| Tahap 1 — MVP offline | US-02, US-04, US-05, US-07, US-12 + BR-01 s.d. BR-13 | Drift lokal, tanpa login, satu pengguna per perangkat |
| Tahap 2 — Backend | US-01 (login), sinkronisasi ke Spring Boot + MySQL | Drift tetap disimpan lebih dulu, dikirim lewat antrean (kriteria SY, B.3) |
| Setelah Tahap 2 — Should | US-17 (Profil) + prototipe UI Premium (bagian 6) | Dikerjakan setelah B.3, sebelum Rilis 2 |
| Rilis 2 — Should | US-03, US-06, US-08, US-09 | Katalog, filter |
| Rilis 3 — Could | US-10, US-11, US-13, US-16 | Metode bayar, ekspor, tautan batal, log |
| Won't | Deteksi otomatis dari mutasi/email, pembayaran dari aplikasi, kurs real-time, admin katalog dan kategori (US-14, US-15) | |

Perubahan dari AFL 1: US-14 turun dari Must ke Should. Katalog layanan dan kategori untuk
tahap 1 disediakan sebagai data seed (lihat `docs/architecture.md`).

Perubahan 9 Des 2026: US-14 dan US-15 (admin) tidak dikerjakan, dan US-17 (Profil) ditambahkan.
Alasannya ada di bagian 6. Tenggat pengumpulan final project: awal Januari 2027.

## 3. User story tahap 1

Acceptance criteria memakai pola "Jika … ketika … maka …" dari AFL 1. Penyesuaian ditandai *(adaptasi)*.

### US-02 — Tambah langganan (Must)

Sebagai pelanggan kasual, saya ingin menambahkan langganan beserta nama, biaya, siklus tagihan,
dan tanggal pembayaran berikutnya agar semua langganan saya tercatat di satu tempat.

1. Jika nama, biaya, siklus, atau tanggal pembayaran kosong, ketika saya menekan Simpan,
   maka kolom tersebut ditandai dan data tidak disimpan.
2. Jika biaya > 0 dan siklusnya mingguan, bulanan, triwulanan, atau tahunan, ketika saya menekan
   Simpan, maka langganan muncul di daftar dengan status ACTIVE.
3. Jika biaya ≤ 0, bukan angka, atau > Rp100.000.000, ketika saya menekan Simpan, maka muncul
   pesan validasi dan data tidak disimpan. *(adaptasi, BR-08)*
4. Mata uang selalu IDR pada tahap 1. *(adaptasi: AFL 1 menyebut IDR sebagai bawaan)*
5. Jika saya memilih kategori dari daftar bawaan, ketika saya menyimpan, maka langganan masuk ke
   tepat satu kategori; jika tidak memilih, masuk "Tanpa Kategori".

### US-04 — Pengingat sebelum tagihan (Must)

Sebagai pelanggan kasual, saya ingin menerima pengingat sebelum tanggal pembayaran agar tidak
tertagih untuk langganan yang saya lupakan.

1. Jika langganan ACTIVE, ketika tersisa 3 hari sebelum tanggal pembayaran, maka saya menerima
   notifikasi pukul 09.00 waktu setempat berisi nama layanan dan nominalnya.
2. Jika saya mengubah pengingat menjadi 1 atau 7 hari sebelumnya, atau mematikannya, ketika saya
   menyimpan, maka pengingat berikutnya mengikuti pengaturan baru.
3. Jika langganan PAUSED, CANCELLED, atau EXPIRED, ketika tanggal pembayarannya mendekat,
   maka aplikasi tidak mengirim pengingat.
4. Untuk satu siklus tagihan, pengingat yang sama hanya muncul satu kali. *(adaptasi, BR-05)*
5. Jika izin notifikasi ditolak, ketika saya membuka dashboard, maka muncul banner yang
   menjelaskan bahwa pengingat tidak aktif dan tombol untuk membuka pengaturan. *(adaptasi, BR-07)*

### US-05 — Ubah atau hapus langganan (Must)

Sebagai pelanggan kasual, saya ingin mengubah atau menghapus langganan agar catatan saya tetap
sesuai ketika harga atau paket berubah.

1. Jika saya mengubah biaya, ketika saya menyimpan, maka daftar dan total di dashboard
   menampilkan biaya baru.
2. Jika saya menekan Hapus lalu mengonfirmasi di dialog, maka langganan beserta pengingat
   terjadwalnya terhapus.
3. Jika dialog konfirmasi muncul dan saya menekan Batal, maka tidak ada yang terhapus.
4. Jika saya mengubah tanggal pembayaran atau siklus, ketika saya menyimpan, maka pengingat
   dijadwalkan ulang dan jadwal lama dibatalkan.

### US-07 — Total pengeluaran (Must)

Sebagai pengguna hemat, saya ingin melihat total pengeluaran bulanan dan tahunan di dashboard
agar saya tahu berapa biaya semua langganan saya.

1. Jika saya punya beberapa langganan ACTIVE dengan siklus berbeda, ketika saya membuka dashboard,
   maka total dihitung menurut BR-01 dan BR-02.
2. Total tampil dalam format rupiah, contoh `Rp1.250.000`. *(adaptasi: total tahunan dihitung
   langsung dari biaya tahunan tiap langganan, lihat BR-01)*
3. Jika saya menambah, mengubah, atau membatalkan langganan, ketika saya kembali ke dashboard,
   maka kedua total sudah diperbarui tanpa perlu menutup aplikasi.
4. Jika tidak ada langganan ACTIVE, maka total menampilkan `Rp0` tanpa error.

### US-12 — Catat free trial (Must)

Sebagai pengguna free trial, saya ingin mencatat free trial beserta tanggal berakhir dan harga
setelah trial agar saya bisa membatalkan sebelum tertagih.

1. Jika saya mengaktifkan opsi "Free trial" di formulir, ketika saya mengisi tanggal berakhir
   dan harga setelah trial lalu menyimpan, maka tersimpan dengan status TRIAL dan menampilkan
   "X hari lagi".
2. Jika item berstatus TRIAL, ketika tersisa 2 hari sebelum tanggal berakhir dan pada hari
   terakhir, maka saya menerima pengingat pukul 09.00 berisi harga yang akan ditagihkan.
3. Jika tanggal berakhir sudah lewat dan saya belum menandainya, ketika aplikasi dibuka,
   maka trial dikonversi menurut BR-06.
4. Jika saya menekan "Saya sudah membatalkan trial ini", maka status menjadi CANCELLED dan
   pengingatnya dibatalkan. *(adaptasi: aplikasi tidak bisa tahu pembatalan di layanan asli)*
5. Jika tanggal berakhir lebih awal dari tanggal mulai, ketika saya menyimpan, maka ditolak
   dengan pesan validasi. *(adaptasi dari TC-23)*

### US-01 — Daftar dan masuk (Must, ditunda ke tahap 2)

Tetap Must Have, tetapi dikerjakan bersama backend. Acceptance criteria sesuai AFL 1:
password minimal 8 karakter, email ganda ditolak dengan pesan "Email sudah digunakan",
password salah menampilkan pesan dan tetap di layar login.

### SY — Sinkronisasi langganan (Tahap 2, B.3) *(2026-12-09, tugas B.3.0)*

Sebagai pengguna yang sudah masuk, saya ingin langganan saya tersimpan di akun dan sama di
setiap perangkat, tanpa kehilangan perubahan saat offline.

Kriteria ini menurunkan keputusan S1–S10 (`docs/progress.md`, entri B.3.0) dan rancangan
`docs/architecture.md` 7.4. Tanda kurung di akhir = subtugas roadmap yang membuktikannya
dengan test otomatis atau uji manual. Pemberitahuan yang disebut di bawah boleh dipangkas
menjadi log saja bila waktu sempit (roadmap B.3).

1. **SY-1** Jika server mati atau HP offline, ketika saya menambah, mengubah, atau menghapus
   langganan, maka perubahan tersimpan di HP seperti tahap 1 tanpa pesan error, dan terkirim
   ke server pada sinkronisasi berikutnya yang berhasil. *(B.3.1, B.3.3, B.3.7)*
2. **SY-2** Jika HP berisi langganan yang dibuat sebelum saya masuk (termasuk data tahap 1),
   ketika saya masuk dan sinkronisasi pertama selesai, maka semua langganan itu tersimpan di
   akun saya, digabung dengan data yang sudah ada di server, dan muncul satu kali
   "N langganan di HP ini disimpan ke akunmu." *(B.3.1, B.3.5)*
3. **SY-3** Jika pengiriman langganan baru terputus setelah server menyimpannya, ketika
   langganan itu dikirim ulang, maka server tidak membuat langganan ganda. *(B.3.3)*
4. **SY-4** Jika saya menambah, mengubah, atau menghapus langganan di perangkat A, ketika
   perangkat B menyinkronkan (dibuka, kembali dari latar belakang, atau "Sinkronkan
   sekarang"), maka perubahan itu tampil di B dan pengingat di B dijadwalkan ulang.
   *(B.3.4, B.3.5, B.3.7)*
5. **SY-5** Jika dua perangkat memajukan tanggal tagihan atau mengonversi trial yang sama
   saat dibuka, ketika keduanya menyinkronkan, maka isi kedua perangkat sama dan tidak ada
   pemberitahuan konflik. *(B.3.3, B.3.7)*
6. **SY-6** Jika langganan yang sama diubah berbeda di dua perangkat, ketika perangkat kedua
   menyinkronkan, maka isi dari server yang dipakai, perubahan di perangkat kedua dibuang,
   dan muncul "<nama> diperbarui dari perangkat lain." *(B.3.3)*
7. **SY-7** Jika langganan sudah dihapus di perangkat lain, ketika HP ini menyinkronkan, maka
   langganan itu terhapus dari HP beserta pengingatnya, juga bila sedang diubah di HP ini;
   dalam kasus itu muncul "<nama> sudah dihapus di perangkat lain." *(B.3.3, B.3.4)*
8. **SY-8** Jika server menolak satu langganan karena datanya tidak valid, ketika
   sinkronisasi berjalan, maka langganan lain tetap terkirim, bagian Akun menampilkan jumlah
   langganan yang gagal disinkronkan, dan langganan itu tidak dikirim lagi sampai saya
   mengubahnya. *(B.3.3, B.3.5)*
9. **SY-9** Jika saya menyimpan perubahan saat sinkronisasi sedang berjalan, ketika data
   server selesai ditarik, maka perubahan saya tidak tertimpa dan terkirim di putaran
   berikutnya. Bila langganan yang sama juga diubah di perangkat lain, SY-6 tetap berlaku
   (isi server menang dengan pemberitahuan). *(B.3.4)*
10. **SY-10** Jika server tidak dapat dihubungi, ketika sinkronisasi otomatis gagal, maka
    tidak ada pesan error; ketika saya menekan "Sinkronkan sekarang", maka muncul "Server
    tidak dapat dihubungi…". Bagian Akun menampilkan jumlah perubahan yang belum terkirim dan
    waktu terakhir disinkronkan. *(B.3.5)*
11. **SY-11** Jika semua perubahan sudah terkirim, ketika saya menekan Keluar dan
    mengonfirmasi, maka semua langganan dihapus dari HP, semua pengingat dibatalkan, dan
    setelah saya masuk lagi (server menyala) langganan saya tampil kembali. *(B.3.6)*
12. **SY-12** Jika masih ada perubahan yang belum terkirim dan server tidak dapat dihubungi,
    ketika saya menekan Keluar dan mengonfirmasi, maka muncul peringatan berisi jumlah
    perubahan yang akan hilang dengan Batal sebagai pilihan yang disorot; Batal → saya tetap
    masuk dan data utuh; "Keluar dan hapus" → keluar seperti SY-11. *(B.3.6)*
13. **SY-13** Jika sesi saya berakhir (401), ketika saya dikeluarkan, maka langganan,
    perubahan yang belum terkirim, dan pengingat tetap di HP; setelah saya masuk lagi dengan
    akun yang sama, perubahan itu terkirim. *(B.3.6)*
14. **SY-14** Jika setelah sesi berakhir yang masuk adalah akun lain, ketika masuk berhasil,
    maka data akun sebelumnya dihapus dari HP sebelum sinkronisasi pertama (dengan peringatan
    bila ada yang belum terkirim) dan tidak pernah terunggah ke akun baru. *(B.3.6)*
15. **SY-15** Jika HP berisi data dari versi sebelum B.3, ketika versi B.3 pertama kali
    dibuka, maka semua langganan dan pengingatnya tetap utuh. *(B.3.1, B.3.7, B.3.H)*
16. **SY-16** Jika database server dikosongkan, ketika HP menyinkronkan, maka langganan yang
    sudah tersinkron terhapus dari HP beserta pengingatnya, sedangkan yang belum terkirim
    bertahan dan diunggah ulang. Ini disengaja: setelah B.3 server adalah sumber kebenaran
    (`docs/architecture.md` 7.4.7). *(B.3.4, B.3.7)*

Perilaku yang disengaja dan bukan cacat: langganan yang dicatat terpisah di dua perangkat
dengan isi sama menjadi dua langganan (tidak digabung berdasarkan nama).

## 4. Aturan bisnis (BR)

Setiap aturan harus punya unit test di `test/domain/`.

### BR-01 — Normalisasi biaya

Setiap langganan dihitung ke **biaya tahunan** dalam rupiah bulat, tanpa pembulatan antara:

| Siklus | Biaya tahunan |
| --- | --- |
| WEEKLY | harga × 52 |
| MONTHLY | harga × 12 |
| QUARTERLY | harga × 4 |
| YEARLY | harga × 1 |

- Total tahunan = jumlah biaya tahunan semua langganan yang dihitung (BR-02).
- Total bulanan = total tahunan ÷ 12, dibulatkan ke rupiah terdekat (0,5 ke atas).
- Akibatnya total bulanan × 12 bisa berbeda dari total tahunan kurang dari Rp12; ini disengaja.
- Contoh uji (dari TC-08): Rp100.000 bulanan + Rp1.200.000 tahunan → tahunan Rp2.400.000,
  bulanan Rp200.000.
- Contoh uji: Rp10.000 mingguan → tahunan Rp520.000, bulanan Rp43.333.

### BR-02 — Status yang dihitung

Hanya ACTIVE yang masuk total dan menerima pengingat tagihan. TRIAL tidak masuk total sampai
dikonversi (BR-06). PAUSED, CANCELLED, EXPIRED tidak dihitung dan tidak diingatkan.

### BR-03 — Tanggal tagihan bergerak maju (roll-forward)

- Saat langganan disimpan, simpan `billingDay` = tanggal (1–31) dari tanggal pembayaran,
  dan untuk YEARLY juga `billingMonth`.
- Saat aplikasi dibuka, setiap langganan ACTIVE yang `nextPaymentDate` < hari ini dimajukan
  satu siklus berulang kali sampai ≥ hari ini.
- MONTHLY/QUARTERLY: maju 1/3 bulan; tanggalnya = `billingDay`, dipotong ke hari terakhir bulan
  bila bulan itu lebih pendek. WEEKLY: maju 7 hari. YEARLY: maju 1 tahun dengan `billingMonth`
  dan `billingDay` (29 Feb → 28 Feb di tahun biasa, kembali 29 Feb di tahun kabisat).
- Contoh uji (dari TC-21): billingDay 31, mulai 31 Jan 2027 → 28 Feb 2027 → 31 Mar 2027 →
  30 Apr 2027 → 31 Mei 2027. Tanggal **tidak** terkunci di 28.
- Contoh uji: billingDay 30, mulai 30 Jan 2028 → 29 Feb 2028 (kabisat) → 30 Mar 2028.

### BR-04 — Pilihan dan batas hari pengingat

- Pilihan: 1, 3 (bawaan), atau 7 hari sebelum, atau mati. Jam tetap 09.00 waktu setempat.
- Jumlah hari harus lebih kecil dari panjang siklus: untuk WEEKLY hanya 1 atau 3 yang boleh;
  7 ditolak dengan pesan validasi. *(adaptasi dari TC-17)*
- Jika waktu pengingat yang dihitung sudah lewat (misalnya langganan dibuat 1 hari sebelum
  tagihan dengan pengingat H-3), jangan jadwalkan untuk siklus ini.

### BR-05 — Satu pengingat per siklus

- Setiap langganan punya ID notifikasi tetap. Menjadwalkan ulang selalu membatalkan jadwal lama
  dulu, sehingga tidak ada notifikasi ganda. *(adaptasi dari TC-15, TC-22)*
- Hanya pengingat terdekat per langganan yang dijadwalkan; siklus berikutnya dijadwalkan saat
  aplikasi dibuka setelah roll-forward (BR-03).

### BR-06 — Konversi dan pembatalan trial

- TRIAL menyimpan `trialStartDate`, `trialEndDate`, dan `priceAfterTrial`.
- Saat menyimpan TRIAL, `priceIdr` diisi sama dengan `priceAfterTrial` (database menolak harga 0).
  Total tetap benar karena TRIAL tidak dihitung (BR-02). *(keputusan 2026-11-17, tugas 2.2)*
- Pengingat trial: H-2 dan H-0 (hari terakhir), pukul 09.00. Keduanya tetap dijadwalkan
  walaupun `reminderDaysBefore` mati (null); `reminderDaysBefore` hanya mengatur pengingat
  tagihan ACTIVE (BR-04). `reminderDaysBefore` TRIAL tetap disimpan supaya pengingat tagihan
  langsung berjalan setelah konversi; form tidak menampilkannya untuk trial. Nilainya diambil
  dari pengingat bawaan di Pengaturan (awalnya 3), disesuaikan ke siklus setelah trial menurut
  BR-04 (bawaan 7 pada siklus mingguan disimpan 3). *(keputusan 2026-11-18, tugas 6.4b)*
- Rentang tanggal di form: tanggal mulai dari hari ini − 1 tahun sampai hari ini (bawaan hari
  ini); tanggal berakhir dari hari ini sampai hari ini + 1 tahun (dipotong ke akhir bulan
  seperti BR-03). Mode ubah: tanggal lama di luar rentang tetap boleh (pola BR-13).
  `nextPaymentDate` dan `billingDay`/`billingMonth` TRIAL diturunkan dari `trialEndDate`;
  rentang BR-13 tidak berlaku. Toggle "Free trial" hanya bisa diganti di mode tambah.
  *(keputusan 2026-11-17, tugas 5.1)*
- Jika hari ini > `trialEndDate` dan status masih TRIAL, maka saat aplikasi dibuka:
  status → ACTIVE, harga → `priceAfterTrial`, `nextPaymentDate` → `trialEndDate` lalu
  roll-forward (BR-03), `isConverted` → true, `statusChangedAt` → hari ini.
  *(adaptasi dari TC-24)*
- Tombol "Saya sudah membatalkan trial ini": status → CANCELLED, pengingat dibatalkan.

### BR-07 — Izin notifikasi

- Minta izin notifikasi saat pengguna pertama kali menyimpan langganan dengan pengingat aktif,
  bukan saat aplikasi pertama dibuka.
- Jika ditolak, aplikasi tetap berfungsi penuh; dashboard menampilkan banner (US-04 AC5).
- Android 13+: izin `POST_NOTIFICATIONS`. Untuk jam 09.00 yang tepat, gunakan mode exact bila
  diizinkan, dan fallback ke inexact bila izin exact alarm tidak ada.
- Dialog izin hanya diminta **sekali** di semua platform, termasuk Android 13+ (yang bisa
  menampilkan dialog lagi setelah penolakan pertama). Penandanya disimpan di
  shared_preferences lewat `requestPermissionOnce()` di lapisan data:
  - penanda ditulis setelah dialog benar-benar dijawab, bukan sebelumnya;
  - bila izin sudah diberikan (misalnya lewat pengaturan HP), dialog tidak ditampilkan;
  - ViewModel cukup memanggil `requestPermissionOnce()`, sehingga aturannya bisa dites
    dengan versi palsu.
  Setelah itu, pengguna yang menolak menyalakan pengingat lewat banner dashboard (US-04 AC5).
  *(keputusan 2026-11-17, tugas 6.1)*
- Banner dashboard (US-04 AC5) tampil bila izin tidak aktif **dan** ada langganan yang mendapat
  pengingat: TRIAL, atau ACTIVE dengan pengingat tagihan menyala. Banner tidak bisa ditutup dan
  hilang sendiri setelah izin dinyalakan (izin diperiksa ulang setiap aplikasi kembali dari
  latar belakang). Tombol "Buka pengaturan" memanggil `requestPermissionOnce()` dulu: bila dialog
  belum pernah dijawab, dialog yang tampil; bila dialog **baru saja** ditolak di ketukan itu,
  pengaturan HP tidak dibuka. Pengaturan HP hanya dibuka bila dialog sudah dijawab sebelumnya.
  Saat izin berubah dari ditolak menjadi diizinkan, semua pengingat dijadwalkan ulang (BR-11).
  *(keputusan 2026-11-17, tugas 6.4a)*

### BR-08 — Validasi nominal

Biaya dan harga setelah trial: bilangan bulat rupiah, 1 sampai 100.000.000. Input boleh
memakai titik ribuan ("54.990"), disimpan sebagai `54990`.

### BR-09 — Riwayat status

Setiap perubahan status mengisi `statusChangedAt` (untuk US-06 di rilis 2).

### BR-10 — Hapus

Menghapus langganan juga membatalkan semua notifikasi terjadwalnya.

### BR-11 — Batas notifikasi iOS

iOS membatasi jumlah notifikasi terjadwal per aplikasi (64). Jika lebih banyak, jadwalkan
yang paling dekat waktunya lebih dulu; sisanya dijadwalkan saat aplikasi dibuka berikutnya.

### BR-12 — Tampilan

- Format uang: `Rp54.990` (locale id_ID, tanpa desimal).
- Format tanggal: `12 Des 2026`.
- Sisa hari: "Hari ini", "Besok", "X hari lagi".

### BR-13 — Tanggal tagihan berikutnya konsisten dengan siklus

- Tanggal tagihan berikutnya harus di rentang hari ini sampai hari ini + 1 siklus, kedua
  ujungnya termasuk: WEEKLY + 7 hari, MONTHLY + 1 bulan, QUARTERLY + 3 bulan, YEARLY + 1 tahun.
- Penambahan bulan/tahun dipotong ke hari terakhir bulan seperti BR-03: 31 Jan + 1 bulan =
  28 Feb, 29 Feb 2028 + 1 tahun = 28 Feb 2029.
- Mode ubah: batas awal = tanggal lama atau hari ini, mana yang lebih dulu (roll-forward BR-03
  belum tentu sudah berjalan). Tanggal lama yang lebih jauh dari batas akhir (tersimpan sebelum
  aturan ini) tetap boleh selama siklusnya tidak diganti. *(keputusan 2026-11-17, tugas 3.3c)*
- Jika siklus diganti dan tanggal yang sudah dipilih jadi di luar rentang, tanggal dikosongkan
  dan form menampilkan "Siklus diganti. Pilih ulang tanggal, paling lambat 24 Nov 2026."
- Teks bantuan kolom tanggal menyebut batas akhirnya: "Paling lambat 17 Des 2026. …".
  Pesan error menutup teks bantuan, jadi batasnya juga disebut di pesan itu.
- Contoh uji: hari ini 17 Nov 2026 → mingguan 24 Nov 2026, bulanan 17 Des 2026, triwulanan
  17 Feb 2027, tahunan 17 Nov 2027.

## 5. Kebutuhan non-fungsional

| ID | Kebutuhan |
| --- | --- |
| NFR-01 | Daftar dan dashboard tampil < 1 detik untuk 200 langganan di perangkat menengah |
| NFR-02 | Berfungsi penuh tanpa internet pada tahap 1 |
| NFR-03 | Pengingat muncul walaupun aplikasi tidak dibuka berminggu-minggu (dalam batas BR-05/BR-11) |
| NFR-04 | Teks dan kontras mudah dibaca; mendukung mode gelap; ukuran sentuh minimal 48 dp |
| NFR-05 | Tidak menyimpan nomor kartu, CVV, atau data rekening |

## 6. User story rilis berikutnya (ringkas)

- **US-03** pilih layanan dari katalog (ketik "Spo" → Spotify; isi otomatis nama, logo, kategori; "Layanan lain").
- **US-06** jeda/batalkan langganan; filter "Tidak Aktif" dengan tanggal perubahan status.
  - AC2 (dari proposal): "Jika ada langganan yang dijeda atau dibatalkan, ketika saya membuka
    filter Tidak Aktif, maka aplikasi menampilkan langganan tersebut beserta tanggal perubahan
    statusnya." *(sudah dicicil di tugas 5.2b: pilihan "Aktif | Tidak aktif" di tab Langganan)*
  - Pelengkap: Langganan tidak aktif dapat diaktifkan kembali (catatan yang sama, bukan catatan
    baru) lewat tombol 'Aktifkan kembali' di layar detail langganan tidak aktif; pengguna
    menemukannya lewat filter "Tidak aktif". Pengguna memilih tanggal tagihan berikutnya sesuai
    BR-13 dan dapat memperbarui harga; status menjadi ACTIVE dan statusChangedAt diisi hari ini.
  - Aturan (berlaku sejak MVP): langganan tidak aktif (PAUSED, CANCELLED, EXPIRED) hanya bisa
    dilihat dan dihapus. Tombol Ubah di detail disembunyikan; form ubah yang dibuka lewat alamat
    langsung menampilkan "Langganan tidak aktif tidak bisa diubah". Perubahan data langganan
    tidak aktif hanya terjadi lewat alur aktifkan kembali (rilis 2).
    *(keputusan 2026-11-17, tugas 5.2c)*
- **US-08** daftar tagihan 30 hari ke depan, urut terdekat, dengan total periode.
- **US-09** kategori, filter (kategori, status, metode bayar), grafik persentase per kategori.
- **US-14** admin kelola katalog · **US-15** admin kelola kategori: **tidak dikerjakan**
  *(keputusan 2026-12-09)*. Katalog kecil (±25 layanan) dan jarang berubah, jadi dikelola
  lewat migrasi Flyway baru di `substrack-api` (nomor berikutnya; V3 dipakai US-17), sesuai
  praktik aplikasi kecil.
  Kolom `role` dan klaim role di JWT tetap dipertahankan sebagai fondasi bila menu admin
  dibutuhkan kelak. Teks proposal/laporan disesuaikan sebelum presentasi.
- **US-10** metode bayar (alias saja) · **US-11** ekspor PDF/CSV · **US-13** tautan pembatalan · **US-16** log aktivitas (tetap Rilis 3).

Detail acceptance criteria ada di AFL 1 dan disalin ke sini saat rilisnya dikerjakan.

### US-17 — Profil (Should, setelah B.3) *(baru, 2026-12-09; dirinci 2026-12-11, tugas P.1.0)*

Sebagai pengguna, saya ingin halaman Profil untuk mengubah nama tampilan, email, dan password.

- Dibuka dengan mengetuk kartu akun di bagian atas Pengaturan (tata letak final:
  `docs/architecture.md` 7.3). Rancangan teknis: `docs/architecture.md` 7.5; keputusan P1–P11:
  `docs/progress.md` entri P.1.0.
- Nama tampilan opsional. Tidak diminta saat daftar (formulir daftar tetap email + password
  sesuai US-01), diisi lewat Profil. Aturan: spasi di tepi dibuang; kosong setelah itu berarti
  nama dihapus; 1–50 karakter; tanpa baris baru atau karakter kontrol; boleh sama dengan nama
  pengguna lain. Nama tampil di kartu akun dan halaman Profil saja (tidak di Dashboard atau
  notifikasi).
- Mengubah profil membutuhkan server (tidak ada antrean offline seperti langganan).

Kriteria penerimaan (pola "Jika … ketika … maka …"; subtugas yang membuktikannya di
`docs/roadmap.md` P.1). Kriteria awal 9 Des: AC1 (password saat ini wajib) = PR-3, AC2
("Email sudah digunakan") = PR-4, AC3 (token lama di perangkat lain tidak berlaku) = PR-7.

1. **PR-1** Jika saya sudah masuk dan membuka Pengaturan, ketika saya mengetuk kartu akun,
   maka halaman Profil menampilkan nama tampilan saya (atau "Belum diisi") dan email saya.
   *(P.1.4, P.1.5)*
2. **PR-2** Jika saya mengisi nama tampilan 1–50 karakter, ketika saya menyimpan, maka nama
   tampil di kartu akun, juga di perangkat lain yang masuk ke akun yang sama setelah aplikasi
   dibuka ulang. Jika saya mengosongkannya, ketika saya menyimpan, maka nama terhapus dan kartu
   kembali menampilkan email. Nama lebih dari 50 karakter atau berisi baris baru ditolak dengan
   pesan di bawah kolomnya. *(P.1.1, P.1.2, P.1.3, P.1.4)*
3. **PR-3** Jika saya mengganti email atau password, ketika password saat ini kosong atau
   salah, maka muncul "Password saat ini wajib diisi" atau "Password saat ini salah" di bawah
   kolom password saat ini, dan tidak ada yang berubah. *(P.1.2, P.1.4)*
4. **PR-4** Jika email baru sudah dipakai akun lain, ketika saya menyimpan dengan password saat
   ini yang benar, maka muncul "Email sudah digunakan" di bawah kolom email (server menjawab
   409 `EMAIL_TAKEN`) dan email tidak berubah. Email baru yang sama dengan email saya sekarang
   tidak ditolak. *(P.1.2, P.1.4)*
5. **PR-5** Jika saya sudah mengganti email, ketika saya keluar lalu masuk, maka hanya email
   baru yang diterima, dan data langganan saya tetap ada tanpa dialog ganti akun.
   *(P.1.2, P.1.6)*
6. **PR-6** Jika saya mengganti password, ketika password baru tidak memenuhi aturan daftar
   (8–64 karakter, maks 72 byte) atau sama dengan password lama, maka muncul pesan di bawah
   kolom password baru dan password tidak berubah. Jika berhasil, maka hanya password baru
   yang diterima saat masuk berikutnya. *(P.1.2, P.1.4)*
7. **PR-7** Jika saya mengganti password di perangkat A, ketika perangkat B yang masuk ke akun
   yang sama mengirim request berikutnya, maka B keluar dengan pemberitahuan "Sesi tidak valid
   atau sudah berakhir…" dan harus masuk lagi; perubahan yang belum terkirim di B tetap ada dan
   terkirim setelah B masuk dengan password baru. *(P.1.1, P.1.2, P.1.6)*
8. **PR-8** Jika saya mengganti password di perangkat A, ketika penggantian berhasil, maka A
   tetap masuk tanpa pemberitahuan sesi berakhir, juga bila sinkronisasi sedang berjalan saat
   itu. *(P.1.3, P.1.4)*
9. **PR-9** Jika server mati, ketika saya menyimpan perubahan profil, maka muncul "Server tidak
   dapat dihubungi…" dan isian tidak hilang. *(P.1.4)*

- Kebutuhan backend (`substrack-api`): migrasi Flyway V3 (kolom `display_name` dan
  `password_changed_at`, P.1.1), endpoint `PATCH /auth/me`, `PUT /auth/me/email`,
  `PUT /auth/me/password` (P.1.2), beserta test.
- Di luar US-17: verifikasi email, lupa/reset password, hapus akun dari aplikasi, foto profil.

### Prototipe UI "Upgrade ke Premium" (untuk presentasi, bukan fitur) *(2026-12-09)*

Model bisnis yang dipresentasikan: **freemium**.

| Paket | Isi |
| --- | --- |
| Gratis | Semua fitur inti (catat langganan dan free trial, pengingat, dashboard) serta akun dengan cadangan data di server untuk satu perangkat |
| Premium (Rp12.900/bulan atau Rp99.000/tahun) | Sinkronisasi aktif di beberapa perangkat sekaligus, ekspor PDF/CSV, analisis per kategori |

- Baris "SubsTrack Premium" di bagian Akun Pengaturan membuka halaman Upgrade: daftar fitur
  Premium, pilihan harga bulanan/tahunan, dan tombol "Upgrade". Tanpa label "Segera hadir".
- Tombol "Upgrade" tidak memproses pembayaran dan tidak mengubah status akun. Saat ditekan,
  muncul dialog "Pembayaran tidak tersedia di versi demo". Ini sesuai baris Won't
  "pembayaran dari aplikasi" di bagian 2.
- Tanpa perubahan backend. Di presentasi dijelaskan bahwa ini hanya tampilan karena fitur
  premium tidak diimplementasikan.
- B.3 tetap dibangun untuk semua pengguna tanpa pembatasan premium: di aplikasi, sinkronisasi
  berlaku untuk semua akun di perangkat mana pun. Batas "satu perangkat" untuk paket Gratis
  hanya bagian model bisnis yang dipresentasikan. Begitu juga ekspor (US-11) dan analisis
  per kategori (US-09): cakupannya di roadmap tidak berubah.
- Dikerjakan bersama atau setelah US-17.

## 7. Pertanyaan terbuka

1. ~~Apakah demo akhir mata kuliah mewajibkan login/backend? Menentukan apakah tahap 2 masuk sebelum pengumpulan.~~
   **Terjawab (2026-12-09):** fitur akun (login/backend) ditargetkan ada saat pengumpulan final
   project; backend cukup berjalan lokal di MacBook; penilaian lewat presentasi.
