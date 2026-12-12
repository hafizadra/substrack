# Progres

Diperbarui oleh agent setiap kali tugas roadmap selesai. Entri terbaru di atas.

## Status sekarang

- Fase: **P.1 (US-17 Profil) selesai 12 Des 2026**, termasuk P.1.6 dan P.1.H. Tahap 2 (B.2, B.3, termasuk B.2.H + B.3.H) selesai 11 Des
  2026; P.1.0 (dokumen keputusan), P.1.1 (V3, pencabutan token), P.1.2 (tiga endpoint
  profil), P.1.3 (sesi dan repository profil di aplikasi), P.1.4 (layar Profil, tiga
  layar ubah, jeda sinkron R6), P.1.5 (tata letak final Pengaturan), dan F.1 (transisi
  halaman dan geser-balik iOS) selesai 11 Des 2026
- Fase: **P.2 prototipe UI "Upgrade ke Premium" selesai 12 Des 2026**, termasuk uji manual
  MPR-01 … MPR-12 di emulator Android dan iPhone 16 Simulator (`manual_test_premium.md`)
- Tugas berikutnya: **P.3** persiapan presentasi
- Pedoman gaya teks (P.2): teks antarmuka menyapa pengguna dengan **"kamu"** (atau akhiran
  "-mu"), tidak pernah "Anda"; teks tanpa sapaan juga boleh
- Menunggu: notifikasi pengingat demo 14 Des 2026 di iPhone asli (bukti akhir H-3 P.1.H)
- Persiapan presentasi (P.3, belum dijadwalkan, keputusan pemilik 11 Des 2026): bersihkan
  lima akun uji lama B.2 di database `substrack` (`uji@`, `hafiz.uji@`, `hafiz.daftar@`,
  `uji.b25@`, `uji.b29.android@substrack.test`) dengan `DELETE`, **setelah** cadangan
  `mysqldump` lebih dulu, supaya database hanya berisi akun `demo@substrack.com`
- Backlog aplikasi (belum dijadwalkan): **BL-APP-1** form tambah/ubah langganan dan tiga layar
  ubah Profil tidak meminta konfirmasi saat ditutup dengan isian yang belum disimpan. Sejak F.1
  hal ini lebih mudah terpicu lewat geser-balik iOS. Usulan: dialog "Buang perubahan?"
  (`PopScope` + `AlertDialog.adaptive`). Tidak dikerjakan di F.1
- Backlog backend (belum dijadwalkan): BL-API-1, 401 tanpa body ProblemDetail bila baris
  header diawali spasi (entri P.1.2)
- Blocker: tidak ada. Database `substrack` sudah di V3 (cadangan sebelum V3:
  `~/Documents/project/_review/substrack_sebelum_v3.sql`). iPhone asli berisi build B.3 (HEAD
  `d588880`, release) dan masih masuk ke akun presentasi `demo@substrack.com` dengan 5
  langganan demo setelah V3; akun ini tidak disentuh selama P.1

## Log

<!-- Format:
### YYYY-MM-DD — Tugas X.Y: judul
- Yang dibuat/diubah:
- Keputusan penting dan alasannya:
- Catatan untuk sesi berikutnya:
-->

### 2026-12-12 — Tugas P.2: prototipe UI "Upgrade ke Premium"
- Yang dibuat: `lib/domain/models/premium_plan.dart` (`PremiumPlan`, harga `int` 12900 dan
  99000); `lib/ui/premium/widgets/premium_screen.dart` (`PremiumScreen`, `premiumPriceText`);
  `lib/ui/premium/widgets/premium_demo_dialog.dart`; `lib/ui/settings/widgets/premium_tile.dart`;
  test `premium_tile_test`, `premium_screen_test`, `premium_demo_dialog_test`;
  `docs/manual_test_premium.md`.
- Yang diubah: `settings_screen.dart` (komentar penanda P.2 → `PremiumTile`), `app_router.dart`
  (`AppRoutes.premium`, rute `/settings/premium` dengan `_page`); `app_scenarios.dart` (skenario
  "Premium" dan "Dialog Premium demo", jadi ikut `accessibility_test` dan `text_scale_test`);
  satu test baru masing-masing di `ios_back_swipe_test` dan `page_transition_test`; dokumen
  `architecture.md` (7.3 hasil P.2, rute), `acceptance_test_mvp.md` (bagian 7), `roadmap.md`.
  Tidak ada package baru; `pubspec.yaml`, `android/`, `ios/`, backend tidak berubah.
- Keputusan pemilik: batas paket Gratis **hanya informasi** (pilihan A), supaya akun demo dan
  sinkronisasi dua perangkat tidak terganggu; tanpa perubahan backend; teks dialog "Ini versi
  demo untuk presentasi. Tidak ada tagihan, dan status akun tidak berubah." dengan tombol
  "Mengerti"; subjudul baris "Multi-perangkat, ekspor, analisis"; pilihan paket di
  `StatefulWidget` lokal tanpa ViewModel (alasan di architecture.md 7.3). Baris Premium
  dibuat sebagai kartu sendiri, bukan di dalam kartu akun, supaya pembaca layar tidak
  menggabungkannya dengan tombol Profil.
- Test lama (R5), diubah dengan izin pemilik, hanya cara menemukan elemen kecuali dua test T2:
  - `settings_layout_test` "belum ada Premium …" diganti "baris Premium tepat di antara kartu
    akun dan Sinkronisasi; tidak ada 'Segera hadir'" (jarak dan urutan tetap ketat); test
    urutan ditambah posisi Premium.
  - `settings_screen_test` "… belum ada Profil dan Premium": `findsNothing` → `findsOneWidget`
    untuk Premium, judul "… belum ada baris Profil".
  - Kelompok A (`settings_screen_test` tiga test "Lihat notifikasi terjadwal", empat varian):
    baris debug terdorong ke luar layar 600 dp; ditambah `scrollUntilVisible` sebelum `tap`.
  - Kelompok B (`page_transition_test` "Keluar → Masuk …" dua varian, tiga test
    `app_router_test` lewat helper `_signOut`): baris Keluar terbangun tetapi tertutup tab
    bawah; `scrollUntilVisible(tile.hitTestable(), 100)`.
- Test baru atas permintaan pemilik: layar 600 dp, Keluar disejajarkan ke tepi bawah daftar →
  utuh di atas tab bawah, bisa diketuk (dialog lalu Batal); ujung daftar tidak tertutup.
- Uji mutasi: semua test baru bisa gagal (rincian di `acceptance_test_mvp.md` bagian 7). Dua
  mutasi pertama yang lolos ternyata tidak mengubah perilaku: melepas `MergeSemantics` (ListTile
  sudah menggabungkan semantics) dan `extendBody` saja (ListView menambah padding bawah). Test
  Keluar diperketat setelah mutasi: semula `ensureVisible` menaruh Keluar di atas layar sehingga
  pemeriksaannya lolos begitu saja. Skenario "Dialog Premium demo" kini memastikan dialog
  benar-benar terbuka.
- Temuan gaya teks: tidak ada "Anda" di aplikasi; "kamu"/"-mu" dipakai di dialog Keluar,
  dialog ganti akun, banner izin notifikasi, Beranda kosong, dan pesan unggahan pertama.
  Dialog Premium tanpa sapaan. Tidak ada teks yang diubah; pedoman dicatat di status.
- Hasil: `flutter analyze` bersih; `flutter test` 1789 lulus (1737 + 52).
- Uji manual (12 Des 2026): MPR-01 … MPR-08, MPR-10, MPR-11 lulus di emulator `Medium_Phone`
  dan iPhone 16 Simulator (oleh pemilik); MPR-09 dilewati (opsional). Akun uji
  `uji.p2.emu@` (id 42) dan `uji.p2.sim@substrack.test` (id 43) dihapus dengan `DELETE`;
  0 akun `id` ≥ 26; sidik demo sama sebelum dan sesudah; file sidik dihapus. Backend
  dimatikan untuk MPR-08 dan tidak dinyalakan lagi (port 8080 kosong); kedua `flutter run`
  dihentikan, emulator dan Simulator tetap menyala. iPhone asli tidak disentuh.
- Catatan untuk sesi berikutnya: P.3 boleh memakai halaman Premium untuk menjelaskan model freemium; ekspor dan analisis
  per kategori belum diimplementasikan dan sinkronisasi berlaku untuk semua akun.

### 2026-12-12 — Tugas P.1.H: uji di iPhone asli, P.1 selesai
- Yang diubah: hanya dokumen. `manual_test_profile.md` (hasil H-0 … H-14 dan catatan P.1.H;
  koreksi tombol ◁ Android di MTP-09/S-3), `acceptance_test_mvp.md` bagian 6 (status),
  `roadmap.md` (P.1.H dan P.1 dicentang), entri ini dan koreksi yang sama di entri P.1.6. Kode,
  `pubspec.*`, `android/`, `ios/` tidak berubah (`git diff ios/ android/` kosong setelah build).
- Persiapan: HEAD `bdc7b97`; iPhone 16 Pro (iOS 27.2.1) tersambung kabel dan Wi-Fi yang sama
  dengan Mac (**bukan hotspot**: SIM pemilik tanpa paket data); IP Mac di en0 tetap
  10.13.254.11; backend lokal pada database `substrack` di `*:8080`, health `UP` lewat IP Mac;
  `./scripts/run_device.sh --release` dipasang di atas build B.3 tanpa menghapus aplikasi
  (Flutter mengenali iPhone sebagai perangkat "wireless", pemasangan tetap berhasil).
- Hasil (oleh pemilik, enam langkah ringkas, dipetakan ke H-0 … H-14): langsung masuk ke
  Beranda akun demo tanpa layar Masuk dan tanpa "Sesi tidak valid…", 5 langganan (R4);
  Pengaturan: kartu akun "D" + `demo@substrack.com`, Sinkronisasi, Pengingat bawaan, Keluar di
  bawah; "Sinkronisasi selesai."; Profil dengan tab bawah tetap; geser-balik dengan jari dari
  Profil, layar Nama, Email, Ubah password, dan detail Netflix (geser sedikit tetap, geser
  penuh kembali); izin notifikasi SubsTrack aktif. Akun demo tidak dikeluarkan dan tidak
  diubah. Langkah susulan (12 Des, pemilik): geser dari tengah tidak menutup Profil (H-9), antartab
  langsung tanpa animasi geser (H-11), tutup dari pengalih aplikasi lalu buka → Beranda demo
  dengan 5 langganan (H-13). H-1 (pengecekan sebelum pasang) tidak dicatat terpisah; keadaan
  build B.3 di akun demo tercatat 11 Des.
- Sidik demo (baris user termasuk hash password, 5 langganan) sama sebelum dan sesudah; 0 akun
  `id` ≥ 26; file sidik dihapus. `flutter run` release dan backend dihentikan, port 8080
  kosong; aplikasi tetap terpasang di iPhone.
- Koreksi pemilik untuk P.1.6: tombol ◁ Android dari layar Email dan Ubah password kembali ke
  Profil sudah diuji di S-1 dan S-2 (sesuai).
- Catatan untuk sesi berikutnya: bukti akhir pengingat = notifikasi demo 14 Des 2026 muncul di
  iPhone; catat hasilnya di `manual_test_profile.md` H-3. Bila tidak muncul, periksa dulu izin
  dan daftar langganan demo sebelum mengubah apa pun. Build release di iPhone menanam alamat
  `http://10.13.254.11:8080`; bila IP Mac berubah, pasang ulang dengan `run_device.sh`.

### 2026-12-11 — Tugas P.1.6: pemeriksaan menyeluruh Profil (selesai 12 Des 2026)
- Yang dibuat/diubah: `test/ui/profile/profile_two_devices_test.dart` (baru, 2 test: PR-5,
  PR-7; server palsu satu akun di dalam file itu, test lama dan fake bersama tidak diubah);
  `change_email_screen_test.dart` (+1 test PR-9, Android + iOS); `profile_flow_test.dart`
  (hanya nama test: "ketuk email" → "ketuk kartu akun"); `docs/manual_test_profile.md` (baru:
  MTP-01 … MTP-10, bagian 4 iPhone); `acceptance_test_mvp.md` bagian 6 (matriks PR-1 … PR-9
  dan keputusan); `architecture.md` 7.4 (empat sebutan "bagian Akun" → "bagian
  Sinkronisasi") dan tabel rute `/settings` di bagian 3; roadmap (P.1.6 belum dicentang, P.1.H ditulis ulang). `lib/`, `ios/`,
  `android/`, `pubspec.*`, dan `substrack-api` tidak berubah; tidak ada package baru.
- Pemeriksaan: `substrack-api` HEAD `4e99a38` bersih, `./mvnw test` **440** test, 0 gagal.
  Aplikasi: build_runner tanpa perubahan file, `dart format --set-exit-if-changed` 0 berubah,
  `flutter analyze` bersih, `flutter test` **1733 → 1737**, semua lulus.
- Uji mutasi (semua dikembalikan, `git diff lib/` kosong): `profile_two_devices_test` gagal
  bila `changeEmail` tidak menyimpan email baru (PR-5), `GET /auth/me` saat dibuka tidak
  memperbarui sesi (PR-5), penjaga ganti akun menganggap akun yang sama sebagai akun lain
  (PR-7), ganti password tanpa `profileUpdated` (PR-7), 401 menghapus data di HP (PR-7), atau
  server palsu tidak mencabut token (PR-7). Test PR-9 layar Email gagal bila kolom password
  dikosongkan saat gagal atau pesan form tidak ditampilkan. Peringatan Drift "AppDatabase
  multiple times" muncul seperti di `subscription_sync_two_devices_test` (dua database
  in-memory, disengaja).
- Keputusan pemilik (11 Des 2026): penomoran PR mengikuti requirements (PR-1 … PR-9). K2 yang
  utama = K2 P.1.1 (token tanpa `iat`; Spring mengisi `iat = exp − 1`); K2 P.1.4 dan F.1 tetap
  di matriks. R6 dan bacaan pembaca layar cukup dibuktikan test otomatis (sudah lolos uji
  mutasi). Lima akun uji lama B.2 dibiarkan (lihat "Status sekarang"). Di iPhone asli akun demo
  tidak dikeluarkan dan tidak diubah; P.1.H hanya pemasangan di atas B.3 (R4), pengingat tetap
  terjadwal, kartu akun dan Profil demo, dan geser-balik dengan jari.
- Database `substrack` (hanya baca): 0 akun ber-`id` ≥ 26 (semua akun P.1 sudah terhapus),
  6 akun total, tidak ada langganan tanpa pemilik. Sidik demo (baris user termasuk hash
  password, 5 langganan) **sama** dengan cadangan sebelum V3, `display_name` dan
  `password_changed_at` masih NULL; sama juga di awal dan akhir sesi. Hash tidak ditampilkan;
  file sidik dan skripnya di scratchpad sudah dihapus.
- Komentar "bagian Akun" di `sync_status_view_model.dart`, `providers.dart`,
  `sync_prefs.dart` tetap dibiarkan (keputusan P.1.5).
- Keputusan lanjutan pemilik (11 Des 2026): (1) H-3 = cek izin di Pengaturan iOS →
  Notifikasi → SubsTrack; **tidak** memasang build debug di iPhone asli; bukti akhir =
  notifikasi 14 Des muncul; penjadwalan ulang saat dibuka dijaga
  `daily_maintenance_provider_test` dan `subscription_maintenance_service_test`. (2) Putaran
  MTP tidak diulang karena kode aplikasi tidak berubah sejak F.1; setiap MTP dicocokkan dengan
  uji yang tercatat (`manual_test_profile.md` bagian 3). Tercakup: MTP-01, 02, 03, 06, 07, 08,
  10. Belum tercatat di uji mana pun: MTP-04 (b) Simpan nonaktif untuk email sendiri, MTP-05
  tombol mata dan "hanya dua kolom" (hanya test widget), MTP-09 geser-balik per layar
  Profil/Nama/Email/Password → putaran susulan S-0 … S-4; P.1.6 belum dicentang. (3) Tabel
  rute `/settings` di architecture bagian 3 diperbaiki.
- Koreksi pemilik: geser-balik iOS di Profil dan layar Nama sudah diuji di F.1 T5 dan T6
  (iPhone 16 Simulator, 11 Des); yang belum hanya layar Email dan Ubah password.
- Putaran susulan (12 Des 2026, oleh pemilik; emulator Medium_Phone + iPhone 16 Simulator,
  build debug, backend lokal pada database `substrack`): S-0 akun `uji.p16.emu@` dan
  `uji.p16.sim@substrack.test`; S-1 Simpan tetap nonaktif untuk email sendiri dengan huruf
  besar dan dengan spasi di tepi (kedua perangkat); S-2 Ubah password hanya dua kolom, ikon
  mata tiap kolom hanya membuka/menutup kolomnya sendiri, tanpa menyimpan (kedua perangkat);
  S-3 iPhone: geser-balik dari Ubah password dan Email ke Profil, Profil ke Pengaturan dengan
  tab bawah tetap. Android: dari layar Email dan Ubah password kembali ke Profil dengan tombol ◁ (dijalankan
  di S-1 dan S-2, sesuai); Profil dan Nama sudah di P.1.5 M2. S-4: sidik demo dicatat sebelum uji; akun uji id 40 dan
  41 (0 langganan) dihapus dengan DELETE; 0 akun `id` ≥ 26, 6 akun, tidak ada langganan tanpa
  pemilik; sidik demo **sama**; file sidik dihapus. Backend dan kedua `flutter run` dihentikan,
  port 8080 kosong.
- Catatan untuk sesi berikutnya: catatan P.1.4 dan F.1 hanya mencatat langkah per kriteria
  (daftar langkah rinci tidak disimpan), jadi pencocokan MTP memakai tingkat itu. P.1 tinggal
  P.1.H.

### 2026-12-11 — Tugas F.1: transisi halaman dan geser-balik iOS
- Yang diubah: `lib/routing/app_router.dart` (+ `.g.dart`, hanya hash). Semua `builder:`
  diganti `pageBuilder:` lewat `_page` (`MaterialPage`) dan `_instantPage`
  (`NoTransitionPage`). Isi rute `edit` dipindah ke `_subscriptionEditScreen`. Test baru:
  `test/routing/ios_back_swipe_test.dart` (dipindah dari `_review/`, hanya komentar kepala
  yang diubah, dengan izin) dan `page_transition_test.dart` (6 test × Android/iOS). Dokumen:
  `architecture.md` bagian 3 (Transisi halaman: tabel rute, penyebab bug, alasan pilihan A,
  migrasi `material_ui` setelah presentasi) dan bagian 8. 1717 → 1733 test, semua lulus.
  `ios/`, `android/`, `pubspec.*` tidak berubah; tidak ada package baru.
- Keputusan (disetujui 11 Des 2026): **K1** shell memakai `NoTransitionPage`, tanpa
  `_InstantMaterialPage`. Akibatnya layar tab diam (tanpa parallax iOS) saat detail atau form
  masuk; di Pengaturan → Profil parallax tetap ada. **K2** Masuk ↔ Daftar tanpa animasi.
  Antartab tidak beranimasi karena `IndexedStack`.
- R5: `ios_back_swipe_test` dijalankan dulu di kode lama: 3 gagal, 1 lulus. Setelah
  `app_router.dart` diubah, `flutter test` dijalankan tanpa menyentuh test lama: **tidak ada test
  lama yang gagal**. Rencana dibuat dari percobaan di salinan repo di scratchpad (`git archive`,
  tanpa `.env` dan `docs/source/`), yang sudah dihapus.
- Uji mutasi (semua dikembalikan): shell → `MaterialPage` membuat Masuk/Daftar → Beranda
  gagal; `_instantPage` → `MaterialPage` membuat 8 test pengalihan dan Masuk ↔ Daftar gagal;
  `_page` → `NoTransitionPage` (= kode lama) membuat 3 test geser-balik dan pembanding detail
  beranimasi gagal. Test antartab hanya pengaman regresi (tidak terpengaruh jenis Page).
- Uji manual (11 Des 2026, emulator Medium_Phone + iPhone 16 Simulator lewat DeviceHub
  Xcode 27, database `substrack`, akun uji sementara `uji.f1.emu@`/`uji.f1.sim@substrack.test`):
  T1–T11 sesuai di kedua perangkat. Geser-balik iPhone mengikuti seretan (dilepas sepertiga
  → tetap di detail, lebih dari setengah → daftar), dan kini juga bisa dengan mouse. T9: form
  tambah tertutup lewat geser-balik tanpa konfirmasi, tanpa langganan tersimpan (BL-APP-1).
  Akun uji dihapus dengan DELETE (2 akun, 4 langganan lewat `ON DELETE CASCADE`). Sidik
  `demo@substrack.com` (baris user termasuk hash password, 5 langganan) identik dengan
  catatan sebelum uji; file sidik dihapus. Akun salah ketik `uji.f1.emu@substrsck.test` (id
  37, tanpa langganan) yang terbuat saat uji juga dihapus dengan izin pemilik.
- Catatan untuk sesi berikutnya: BL-APP-1 (dialog "Buang perubahan?") belum dijadwalkan.
  Router kecil di `test/ui/profile/profile_test_app.dart` masih memakai `builder:` (tanpa
  transisi), sengaja dibiarkan. Migrasi ke `material_ui` dipertimbangkan setelah presentasi.

### 2026-12-11 — Tugas P.1.5: tata letak final Pengaturan
- Yang dibuat: `lib/ui/settings/widgets/account_card.dart` (`AccountCard`, `accountInitial`),
  `sync_section.dart` (judul "Sinkronisasi" + `SyncStatusTile`), `sign_out_tile.dart`
  (`Divider` + baris Keluar; `_signOut` dipindah apa adanya). Diubah: `settings_screen.dart`
  (urutan kartu akun → Sinkronisasi → Pengingat bawaan → Keluar → alat debug; komentar
  penanda P.2), `sync_status_tile.dart` (komentar). Dihapus: `account_section.dart`. Test
  baru: `account_card_test.dart` (17) dan `settings_layout_test.dart` (12), Android + iOS.
  Dokumen: `architecture.md` 7.3 (hasil P.1.5), catatan di MTA-05 `manual_test_auth.md`
  (kolom hasil tidak diubah), roadmap (P.1.5, F.1 baru). 1688 → 1717 test, semua lulus.
  `ios/`, `android/`, `pubspec.yaml` tidak berubah; tidak ada package baru.
- Keputusan (disetujui 11 Des 2026): **D1** judul "Akun" dihapus (diagram 7.3); **D2** slot
  Premium hanya komentar penanda, tanpa baris yang tampil (T2); **D3** keterangan "Akun yang
  sedang dipakai" hilang, subjudul kartu = email atau "Atur profil". Tambahan pemilik:
  lingkaran inisial disembunyikan dari pembaca layar (`ExcludeSemantics`) dan kartu
  dibacakan sebagai satu node: label "nama⏎email" (atau "email⏎Atur profil"), petunjuk
  "Membuka Profil", tombol. Inisial per *grapheme* (`String.characters`, diekspor
  `flutter/widgets.dart`), jadi emoji di awal nama utuh.
- R5: kode dipindah dulu, lalu `flutter test` tanpa menyentuh test lama. **Hanya satu yang
  gagal**: `settings_screen_test` › "menampilkan email dan Keluar…" (`find.text('Akun')`);
  diganti `find.byKey(const Key('accountCard'))` dengan izin khusus (D1). T2–T6 (baris
  debug diketuk tanpa gulir) lulus, jadi `scrollUntilVisible` tidak ditambahkan. Dengan
  izin: "belum masuk → bagian Akun tidak tampil" diganti pemeriksaan dan namanya menjadi
  "belum masuk → kartu akun tidak tampil" (sebelumnya selalu lulus); test di
  `sync_status_tile_test` hanya diganti namanya ("… bagian Sinkronisasi …").
- Uji mutasi: tanpa `ExcludeSemantics` test pembaca layar gagal; tanpa `MergeSemantics`
  tetap lulus karena `ListTile` sudah menggabungkan semantics (pembungkus dipertahankan untuk
  tahap UI iOS); Sinkronisasi dan Pengingat ditukar → test urutan gagal. Semua dikembalikan.
- Uji manual (11 Des 2026, emulator Android Medium_Phone API 36 + iPhone 16 Simulator iOS
  18.6, database `substrack`, akun uji sementara `uji.p15.emu@`/`uji.p15.sim@substrack.test`,
  lalu diganti ke `uji.p15b.…` di M4): M1, M3, M4, M5 (backend dimatikan lalu dinyalakan),
  M6, M7, M8 sesuai di kedua perangkat; M2 sesuai di Android. M2 di iPhone sesuai lewat
  tombol ‹ (kartu menampilkan nama baru), tetapi geser-balik dari tepi kiri gagal di Profil
  **dan** di detail langganan. M9 (pembaca layar) dilewati, karena sudah dijaga test
  otomatis yang lolos uji mutasi. Akun uji dihapus dengan DELETE (2 akun, 2 langganan); sidik
  `demo@substrack.com` (baris user termasuk hash password, 5 langganan) identik dengan
  catatan sebelum uji, dan file sidik dihapus.
- **Temuan (bukan dari P.1.5): tidak ada transisi halaman sejak tugas 0.4.** go_router 18
  (CHANGELOG 18.0.0: "Migrates to material_ui and cupertino_ui") mencari `MaterialApp` dari
  package `material_ui` lewat `findAncestorWidgetOfExactType<MaterialApp>()`, sedangkan
  aplikasi memakai `MaterialApp` dari `flutter/material.dart` (kelas berbeda). Akibatnya
  semua rute `builder:` menjadi `NoTransitionPage`: tidak ada animasi perpindahan di kedua
  platform dan tidak ada geser-balik di iOS. Kegagalan di Simulator bukan karena mouse.
  Dibuktikan dengan aplikasi go_router minimal (juga `NoTransitionPage`) dan dengan
  `pageBuilder` → `MaterialPage` (geser dari tepi menutup halaman). Perbaikan dijadwalkan di
  **F.1** (pilihan A). Test `ios_back_swipe_test.dart` (tiga dari empat gagal sebelum
  perbaikan) disimpan di luar repo: `~/Documents/project/_review/ios_back_swipe_test.dart`.
- Catatan untuk sesi berikutnya: rencana F.1 wajib menjelaskan rute mana yang beranimasi dan
  mana yang tidak (antartab dan pengalihan otomatis Masuk → Beranda, Keluar → Masuk tidak
  bergeser seperti push), dan daftar test lama yang mungkin terdampak animasi (R5). Komentar
  "bagian Akun" di `sync_status_view_model.dart`, `providers.dart`, `sync_prefs.dart`, dan
  file data lain sengaja dibiarkan (aturan kerja 2). Geser-balik dengan jari diuji di iPhone
  asli pada P.1.H.

### 2026-12-11 — Tugas P.1.4: layar Profil, tiga layar ubah, jeda sinkron saat ganti password
- Yang dibuat: `lib/ui/profile/widgets/` (`profile_screen.dart`,
  `edit_display_name_screen.dart`, `change_email_screen.dart`, `change_password_screen.dart`,
  `profile_widgets.dart` berisi `ProfileRow`, `ProfileFormLayout`, `ProfileTextField`,
  `ProfilePasswordField`, `ProfileSaveButton`); `lib/ui/profile/view_models/`
  (`profile_form_state.dart` dan tiga ViewModel `Notifier` + `.g.dart`);
  `lib/utils/profile_validators.dart`. Diubah: `app_router.dart` (+ `.g.dart`; rute
  `/settings/profile/…` di dalam cabang Pengaturan, perbaikan refresh di bawah),
  `account_section.dart` (baris email bisa diketuk, chevron), `auth_form_fields.dart`
  (`labelText` opsional). Test baru (87): validator, tiga test ViewModel, balapan R6
  (`change_password_sync_pause_test.dart`), widget Profil dan tiga layar ubah (Android + iOS),
  alur dari Pengaturan dengan router asli. 1601 → 1688 test, semua lulus; tidak ada test lama
  yang diubah. `ios/`, `android/`, `pubspec.yaml` tidak berubah.
- Keputusan (disetujui 11 Des 2026): **K1** pintu masuk sementara = baris email di bagian Akun
  (tanpa baris baru, jadi "Keluar" tidak bergeser); **K2** ganti password: `ServerUnreachable`
  dan `UnexpectedFailure` diberi kalimat "Tidak dapat memastikan password sudah diganti…"
  (`AuthFailure` tidak diubah); **K3** validasi di ViewModel (T1); **K4** `PasswordField.labelText`;
  **K5** folder `lib/ui/profile/`.
- Temuan saat implementasi (disetujui): test alur dengan router asli menunjukkan layar ubah
  muncul lagi setelah Simpan. Penyebab: `profileUpdated` mengubah sesi → router memeriksa
  ulang redirect → pemeriksaan selesai setelah `pop` dan memasang tumpukan lama. Perbaikan:
  router hanya diperiksa ulang bila keadaan yang dibaca `authRedirect` berubah.
- R6: test balapan memakai `RemoteAuthRepository`, `AuthInterceptor`, dan sinkronisasi asli
  dengan server palsu yang mencabut token lama begitu ganti password tersimpan. Test kontrol
  tanpa tahanan menunjukkan HP ikut keluar; uji mutasi (baris `pause()` dihapus sementara)
  membuat dua test PR-8 gagal.
- Uji manual (11 Des 2026, emulator Android + iOS Simulator iPhone 16 iOS 18.6, database
  `substrack`, akun uji sementara `uji.p14.emu@`/`uji.p14.sim@`/`uji.p14.lain@substrack.test`):
  M1 PR-1, M2 PR-2 (50 diterima, 51 ditolak, kosong = NULL), M3 PR-3/PR-4, M4 PR-3/PR-6 (pesan
  "harus berbeda" dari server), M5 PR-9 + K2 (server mati), M8 PR-5 (email lama ditolak, data
  ditarik lagi tanpa dialog), M6 PR-2 lintas perangkat + PR-7 + PR-8 (B keluar dengan
  pemberitahuan, perubahan B terkirim setelah masuk dengan password baru): semua sesuai.
  M7 (R6 dengan tangan): tetap masuk dan sinkron berikutnya berhasil, tetapi menurut
  database perubahan langganan tersinkron ~10 detik sebelum password diganti, jadi
  balapannya tidak terjadi; bukti R6 bersandar pada test otomatis. Akun uji dihapus; sidik
  `demo@substrack.com` (hash password, nama, `password_changed_at`, 5 langganan) sama
  dengan sebelum uji. Catatan: build P.1.4 sempat terpasang di iPhone 18 Pro yang jendelanya
  tidak terlihat, lalu dipasang ulang ke iPhone 16.
- Catatan untuk sesi berikutnya: P.1.5 mengganti baris email (K1) dengan `AccountCard`.
  `pageBack()` di test widget dengan aplikasi asli tidak bekerja (tooltip "Kembali", locale
  id_ID); pakai `find.byTooltip('Kembali')`.

### 2026-12-11 — Tugas P.1.3: `AuthSession.displayName`, repository profil, `profileUpdated`
- Yang dibuat/diubah: `auth_session.dart` (`displayName` opsional, `copyWith` dengan
  `String? Function()?`, `==`/`hashCode`; `toString` tanpa token dan tanpa nama);
  `secure_token_storage.dart` (nama dibaca terpisah dari map pattern; ditulis hanya bila
  tidak null); `auth_repository.dart` + `remote_auth_repository.dart` (`_parseUser` membaca
  nama, `_parseLoginSession` dipakai login dan ganti password, `updateDisplayName`,
  `changeEmail`, `changePassword`); `auth_session_view_model.dart` (`profileUpdated`) dan
  `.g.dart` (hash). Test: `fake_auth_repository.dart` (hanya tambahan, +74/−0) dan empat file
  baru: `secure_token_storage_display_name_test.dart`, `auth_session_display_name_test.dart`,
  `remote_auth_repository_profile_test.dart`, `auth_session_profile_updated_test.dart`.
  1543 → 1601 test, semua lulus; tidak ada test lama yang diubah. `ios/`, `android/`,
  `pubspec.yaml` tidak berubah.
- Test sesi lama ditulis dan dijalankan **sebelum** perubahan: file test final gagal
  kompilasi (getter `displayName` belum ada), jadi dijalankan versi sementara yang bisa
  dikompilasi (lalu dihapus): kasus 1 (JSON B.2.3 tanpa `displayName`) dan 2 (`null`) lulus,
  kasus 3 (nama terbaca) dan 4 (nama tertulis) gagal, sesuai perkiraan.
- Keputusan (disetujui 11 Des 2026):
  - **K-a** `displayName` di Keychain bertipe salah → tetap masuk, nama `null`, item tidak
    dihapus (nama hanya hiasan, diperbarui `GET /auth/me`).
  - **K-b** sesi tanpa nama ditulis tanpa kunci `displayName`, sama persis dengan B.2.3.
  - **K-c** `copyWith(displayName: () => null)` menghapus nama (pola `Subscription`).
  - **K-d** dari server: kunci hilang atau `null` → belum diisi; selain teks → body tidak
    sesuai kontrak (`UnexpectedFailure`).
  - **K-e** `profileUpdated` diabaikan selama pengeluaran sesi karena 401 berjalan.
  - Rincian implementasi: request profil memasang header Bearer dari sesi tersimpan saat
    mulai (pola `fetchProfile`); belum masuk → `SessionExpired` tanpa request. Nama/email
    digabung ke sesi yang tersimpan **saat jawaban tiba** (token terbaru tidak tertimpa);
    token baru ganti password ditulis bila `userId` tersimpan sama. Keluar atau ganti akun
    selama request → tidak ditulis.
  - Batas P.1.3/P.1.4: pause/resume sinkron (R6) dan pesan "Tidak dapat memastikan password
    sudah diganti…" tetap di P.1.4.
- Uji manual (11 Des 2026, database `substrack`, akun uji sementara
  `uji.p13.emu@`/`uji.p13.sim@substrack.test`): build HEAD `8e952fe` dipasang di emulator
  Android dan iOS Simulator, masuk dan menambah langganan → build P.1.3 dipasang di atasnya
  tanpa uninstall → kedua perangkat **tetap masuk**, langganan utuh, email benar (R4). Nama dan
  email akun emulator diubah lewat `curl` → setelah dibuka ulang, Pengaturan menampilkan email
  baru tanpa pemberitahuan sesi berakhir. Emulator semula masuk ke akun demo: antrean diperiksa
  lewat `run-as` (5 baris `synced`, tidak ada pending), lalu `pm clear` atas persetujuan
  pemilik, tanpa request ke server. Akun uji dihapus; akun demo (nama dan
  `password_changed_at` NULL, 5 langganan) tidak berubah.
- Catatan untuk sesi berikutnya: emulator Android tidak lagi masuk ke akun demo. ViewModel
  P.1.4 memanggil repository lalu `profileUpdated(sesi)`; `FakeAuthRepository` sudah punya
  `…Result`/`…Error`/`…Gate`/`…Calls` untuk ketiga method (`changePasswordResult` wajib diisi).

### 2026-12-11 — Tugas P.1.2: tiga endpoint profil (repo `substrack-api`)
- Yang dibuat/diubah di `substrack-api`: `ProfileService`, `EmailUnik` (helper `uk_users_email`,
  dipindah dari `AuthService`), `UpdateDisplayNameRequest`, `ChangeEmailRequest`,
  `ChangePasswordRequest` (baru); `AuthController` (`PATCH /auth/me`, `PUT /auth/me/email`,
  `PUT /auth/me/password` + Swagger), `AuthService` (memakai `EmailUnik`, `BCRYPT_MAX_BYTES`
  package-private), `TokenService.buat(user, iat)`, `User` (`ubahNamaTampilan`, `ubahEmail`,
  `gantiPassword`), `UserRepository.existsByEmailAndIdNot`, README, AGENTS.md. Test baru:
  `ProfileRequestTest`, `UpdateDisplayNameTest`, `ChangeEmailTest`, `ChangeEmailRaceTest`,
  `ChangePasswordTest`, `ProfileLogTest`, `ProfileOpenApiTest`, helper `AkunUji`.
  365 → 440 test, semua lulus; tidak ada test lama yang diubah. Di repo ini hanya dokumen:
  `architecture.md` 7.5.1–7.5.2, `roadmap.md`, entri ini.
- Keputusan (disetujui 11 Des 2026):
  - `PATCH /auth/me` dengan `{}` = `{"displayName": null}` = nama dihapus (record Java tidak
    membedakan kunci tidak dikirim dari null; aplikasi selalu mengirim kuncinya). Tertulis di
    Swagger dan architecture 7.5.2.
  - Nama juga menolak U+2028/U+2029 (`[^\p{Cc}\p{Zl}\p{Zp}]*`), pesan sama. Server sedikit
    lebih ketat daripada HP untuk dua karakter ini; pesan tampil di bawah kolom. Karakter
    kontrol di tepi dibuang `trim()` (sama dengan Dart), jadi yang ditolak hanya di tengah.
  - `ProfileService` terpisah dari `AuthService`; urutan `CurrentUser` → `@Valid` → password
    saat ini → aturan bisnis. `currentPassword` > 72 byte langsung "salah" tanpa BCrypt.
    "Harus berbeda" memakai `equals` terhadap password saat ini yang sudah terbukti cocok.
  - Ganti password: satu `Instant` dipotong ke detik untuk `password_changed_at` dan `iat`
    token baru, dalam satu transaksi; jawaban `LoginResponse`.
  - Test "token lama ditolak" memakai token ber-`iat` satu menit lalu, karena token login di
    detik yang sama tetap lolos (batasan K1). Satu test baru sempat salah (`"Budi\u0007"`
    diterima karena karakter di tepi di-trim); diperbaiki menjadi karakter di tengah.
- Uji manual (11 Des 2026, database `substrack`): terminal dengan akun uji sementara
  `uji.p12@`/`uji.p12b@substrack.test` lewat `curl` (nama, email, password, token lama 401
  di `/auth/me` dan `/subscriptions`, token baru 200, `password_changed_at` = `iat` token baru,
  log tanpa password); pemilik lewat Swagger UI dengan `uji.p12.swagger@substrack.test` (8
  langkah, semua sesuai). Semua akun uji dihapus; sidik `demo@substrack.com` (baris user dan
  5 langganan) sama persis sebelum dan sesudah; akun demo tidak dipakai.
- Backlog **BL-API-1** (temuan saat uji manual, tidak dikerjakan): bila baris header HTTP
  diawali spasi (lipatan baris usang, misalnya ` Authorization: Bearer …`), server menjawab
  401 **tanpa body** ProblemDetail, termasuk di endpoint lama (`GET /subscriptions`,
  `GET /auth/me`); keputusan B.1.4 menghendaki semua 401 ber-body. Aplikasi tidak pernah
  mengirim header seperti itu. Dicatat juga di AGENTS.md `substrack-api`.

### 2026-12-11 — Tugas P.1.1: migrasi V3 dan pencabutan token (repo `substrack-api`)
- Yang dibuat/diubah di `substrack-api`: `V3__profil.sql` (baru: `display_name`,
  `password_changed_at`, CHECK `chk_users_display_name`), `User` (dua field, getter saja),
  `UserResponse` (`displayName`, ikut di register, `login.user`, `GET /auth/me`),
  `StatusPassword` (record baru), `UserRepository.findStatusPasswordById`, `CurrentUser`
  (aturan `iat`), `AuthController` (`GET /auth/me` lewat `CurrentUser`), README, AGENTS.md.
  Test baru: `TokenRevocationTest`, `CurrentUserTokenDicabutTest`, `DisplayNameResponseTest`,
  method baru di `SchemaCheckConstraintTest`. 330 → 365 test, semua lulus. Di repo ini hanya
  dokumen: `architecture.md` 7.5.4 (hasil P.1.1), `roadmap.md`, entri ini.
- Keputusan saat implementasi (disetujui 11 Des 2026):
  - K1: `password_changed_at` dipotong ke detik saat dibandingkan dengan `iat`.
  - K2: password pernah diganti + token tanpa `iat` → 401. Batasan: Spring Security mengisi
    `iat = exp − 1 detik` bila `iat` tidak ada tetapi `exp` ada, jadi K2 hanya berlaku untuk
    token tanpa `iat` dan tanpa `exp`. Hanya berdampak bila kunci JWT bocor (dan pemegang
    kunci bisa memalsukan `iat` juga). `JwtConfig` tidak diubah. Dibuktikan oleh test.
  - `CurrentUser` memakai query kolom `findStatusPasswordById`, bukan `findById` seperti di
    rencana: `findById` mengambil entity dari cache *persistence context*, sehingga tiga test
    lama "token pengguna yang sudah dihapus → 401" gagal. Ketiga test itu lulus tanpa diubah.
  - Test lama yang sengaja diubah karena V3: `SeedDataTest.migrasiV1DanV2TercatatSukses`
    menjadi `migrasiV1SampaiV3TercatatSukses` dengan `containsExactly("1", "2", "3")`
    (pemeriksaan tetap persis). Test baru "nama 51 karakter" mengharapkan penolakan oleh
    panjang kolom `VARCHAR(50)`, karena MySQL menolaknya sebelum CHECK diperiksa.
  - Efek samping: `GET /auth/me` dengan token sah ber-`sub` bukan angka kini 401, bukan 500.
- Cadangan sebelum V3: `mysqldump --no-tablespaces --set-gtid-purged=OFF substrack` ke
  `~/Documents/project/_review/substrack_sebelum_v3.sql` (12.770 byte, izin 600, memuat
  `demo@substrack.com`, diakhiri `Dump completed`). `--single-transaction` ditolak karena
  pengguna `substrack` tidak punya hak FLUSH, jadi dipakai table lock bawaan (backend mati);
  tanpa `--set-gtid-purged=OFF` file berisi `GTID_PURGED` yang membuat pemulihan oleh
  pengguna `substrack` gagal.
- Uji manual (11 Des 2026): backend baru di database `substrack` → Flyway `v3` sukses; sidik
  akun demo (hash baris user, 5 langganan) sama persis sebelum dan sesudah V3; token akun uji
  `uji.p11@substrack.test` yang terbit sebelum V3 → `GET /auth/me` 200 dengan
  `"displayName":null`; akun uji dihapus dan sidik demo dicek lagi (sama). Pemilik: login
  `demo@substrack.com` lewat curl 200; iPhone (build B.3, tidak dipasang ulang, IP Mac
  10.13.254.11) tetap masuk ke demo tanpa pemberitahuan sesi berakhir, 5 langganan utuh,
  "Sinkronkan sekarang" → "Sinkronisasi selesai."
- Catatan untuk sesi berikutnya: P.1.2 mengisi `password_changed_at` dengan waktu yang
  dipotong ke detik dan memakai waktu yang sama sebagai `iat` token baru. Setter `User`
  untuk nama, email, dan password dibuat di P.1.2.

### 2026-12-11 — Tugas P.1.0: dokumen keputusan P.1 (Profil, US-17)
- Yang dibuat/diubah (dokumen saja, tanpa kode): `architecture.md` (7.5 baru: profil;
  catatan "letak bagian Akun sementara" di 7.3 diganti tata letak final; rute Profil di
  bagian 3; keputusan baru di bagian 8), `requirements.md` (US-17: kriteria PR-1 … PR-9 dan
  aturan nama tampilan), `roadmap.md` (rincian P.1.0–P.1.6, P.1.H, urutan pangkas, "Jangan
  dipangkas"), entri ini. Di `substrack-api`: `README.md` (bagian "Rencana P.1" dan baris
  status) dan `AGENTS.md` (baris tugas P.1.1, P.1.2). `lib/`, `test/`, `android/`, `ios/`,
  `pubspec.yaml`, kode dan migrasi `substrack-api`, serta database tidak berubah.
- Keputusan (disetujui 11 Des 2026; rencana lengkap di luar repo:
  `~/Documents/project/_review/p1_rencana.md`, revisi 11 Des):
  - P1: kolom baru `users.display_name VARCHAR(50) NULL` di migrasi V3. Kosong = belum diisi.
    Pilihan "simpan di HP saja" dan "ambil dari email" ditolak karena nama tidak sama di
    semua perangkat dan bertentangan dengan US-17.
  - P2: nama tampilan opsional; di-trim (server dan HP); kosong setelah trim = nama dihapus
    (`null`); 1–50 karakter (unit UTF-16, sama dengan `String.length` Dart dan `@Size` Java);
    tanpa baris baru dan karakter kontrol (`\p{Cc}`), pesan "Nama tidak boleh berisi baris
    baru"; tidak unik. Validasi di HP tidak lebih ketat dari server (prinsip B.2.6).
  - P3: token dicabut lewat kolom `users.password_changed_at DATETIME(3) NULL` (V3). Token
    dengan `iat` lebih awal ditolak 401 `UNAUTHORIZED`. Pemeriksaan di satu tempat,
    `CurrentUser`, untuk semua endpoint bertoken; `GET /auth/me` ikut memakai `CurrentUser`.
    Kolom **tidak diisi** untuk baris lama, jadi `NULL` = belum pernah diganti = token lama
    tetap sah (melindungi token akun demo di iPhone). `token_version` dan denylist ditolak.
  - P4: tiga endpoint terpisah di bawah `/api/v1/auth/me`: `PATCH /auth/me` (nama),
    `PUT /auth/me/email`, `PUT /auth/me/password`. Satu `PATCH` untuk semua ditolak karena
    aturan "password wajib" jadi bercabang.
  - P5: password saat ini salah → 400 `VALIDATION`, `errors.currentPassword` "Password saat
    ini salah", bukan 401 (401 di aplikasi berarti belum/tidak lagi masuk). Password saat ini
    diperiksa **sebelum** email unik, supaya endpoint tidak bisa dipakai menebak email
    terdaftar.
  - P6: ganti email **tidak** mencabut token (token hanya berisi `id` dan `role`). Perangkat
    lain melihat email baru saat dibuka berikutnya (`GET /auth/me`, sudah ada sejak B.2.8).
  - P7: ganti password dijawab token baru (bentuk `LoginResponse`); HP yang mengganti tetap
    masuk, perangkat lain keluar pada request berikutnya (alur 401 B.2.8, data dan antrean
    tetap).
  - P8: nama disimpan sebagai field opsional `displayName` di `AuthSession` (ikut di
    Keychain). JSON sesi lama tanpa field ini **wajib** tetap terbaca (risiko R4: bila tidak,
    akun demo di iPhone keluar sendiri karena aturan B.2.3 "isi rusak dihapus").
  - P9: tata letak final Pengaturan: kartu akun (nama + email, ketuk → Profil) → SubsTrack
    Premium (P.2) → Sinkronisasi → Pengingat bawaan → Keluar sendirian di bawah → alat
    debug. Menggantikan catatan "letak bagian Akun sementara" di architecture.md 7.3.
  - P10: layar Profil = daftar baris (Nama, Email, Ubah password), tiap baris membuka layar
    ubah sendiri. Satu form panjang dan dialog per ubahan ditolak.
  - P11: tidak ada package baru, di aplikasi maupun backend.
  - T1: tombol Simpan di bawah form (`FilledButton`, indikator
    `CircularProgressIndicator.adaptive` saat `isSubmitting`), sama dengan form langganan dan
    layar Masuk/Daftar. Letak di versi iOS diputuskan di tahap UI iOS tanpa mengubah
    ViewModel; syaratnya tombol hanya memanggil `submit()` dan membaca `isSubmitting`.
  - T2: baris Premium tetap tugas terpisah P.2. P.1 hanya menetapkan posisinya (di antara
    kartu akun dan Sinkronisasi) dan tidak membuat baris kosong atau "Segera hadir".
- Catatan revisi pemilik project (11 Des 2026):
  1. Layar ganti password mengikuti K6 (B.2.6): tanpa kolom "Ulangi password"; kolom password
     baru memakai tombol mata (`PasswordField` di `auth_form_fields.dart`).
  2. T1: Simpan di bawah form (lihat di atas).
  3. T2: Premium tetap P.2 (lihat di atas).
  4. R5: test lama yang gagal karena bagian Akun pindah ke atas **dilaporkan satu per satu
     dulu (nama, penyebab, usulan ubahan) sebelum diubah**, di P.1.5; ubahan hanya cara
     menemukan elemen, bukan isi yang diperiksa.
  5. Cadangan `mysqldump` ke `_review/substrack_sebelum_v3.sql` **wajib** sebelum backend
     versi V3 pertama kali dijalankan pada database yang berisi `demo@substrack.com`; tanpa
     cadangan, backend P.1.1 tidak boleh dijalankan pada database itu.
- Penyimpangan dari rencana: kriteria PR di rencana bagian 6 (PR-1 … PR-7) dipecah menjadi
  PR-1 … PR-9 supaya setiap butir yang diminta punya bukti sendiri: aturan password baru
  (PR-6) dan "HP yang mengganti tetap masuk" (PR-8) berdiri sendiri; dua perangkat menjadi
  PR-7, server mati menjadi PR-9. Isi keputusan tidak berubah.
- Catatan untuk sesi berikutnya:
  - P.1.1: cadangan dulu (revisi 5); V3 hanya menambah kolom nullable, tidak mengisi baris
    lama; test `password_changed_at = NULL` → token lama sah ditulis pertama.
  - P.1.3: test pertama = JSON sesi format B.2.3 (tanpa `displayName`) tetap terbaca.
  - Akun `demo@substrack.com` tidak dipakai untuk uji apa pun di P.1 (ganti nama, email,
    password, atau sebagai "akun lain").

### 2026-12-11 — Tugas B.2.H + B.3.H: uji di iPhone asli lewat hotspot
- Yang dibuat/diubah: hanya dokumen. `manual_test_auth.md` bagian 3 (hasil iPhone dan
  catatan), `manual_test_sync.md` bagian 3 (hasil dan catatan putaran bagian 4),
  `acceptance_test_mvp.md` bagian 5 (SY-15 lulus di iPhone asli), `roadmap.md` (B.2.H, B.3.H,
  B.3). Kode, `pubspec.yaml`, `android/`, `ios/` tidak berubah (`git diff ios/ android/`
  kosong setelah build iPhone).
- Hasil: iPhone 16 Pro (iOS 27.2.1), Mac dan iPhone di hotspot yang sama, server lokal
  lewat IP Mac, `./scripts/run_device.sh --release` tanpa menghapus aplikasi.
  - B.3.H ✅: build tahap 1 → build B.3, layar Masuk (SY-15), Daftar akun presentasi, 5
    langganan demo terunggah sekali (SY-2, MySQL id 39–43), tanpa unggah ulang setelah
    tutup–buka; emulator di akun yang sama menarik data tanpa POST (SY-4); perubahan dari
    emulator sampai ke iPhone lewat resume.
  - B.2.H ✅: MTA-01 … MTA-13 dengan `uji.b29.iphone@substrack.test` setelah instal bersih
    (MTA-12 (c) dilewati, build release). Akun uji dihapus dari server sesudahnya.
  - Penutup: masuk lagi ke akun presentasi, data ditarik dari server tanpa dialog ganti akun.
- Keputusan penting dan alasannya:
  - **Akun presentasi = `demo@substrack.com`** (pilihan pemilik saat mendaftar; rencana awal
    `demo@hafizadra.me` tidak dipakai). Akun ini menerima data tahap 1 iPhone; jangan dihapus.
  - Urutan sesi: B.3.H dulu, lalu MTA, karena unggah pertama harus jatuh ke akun presentasi
    dan instal bersih MTA-01 baru aman setelah data demo ada di server.
- Catatan untuk sesi berikutnya: catatan bukan cacat (email kosong setelah 401, dialog kedua
  tidak muncul di MTA-12 (d), izin notifikasi sekali per instalasi, `flutter run` nirkabel
  gagal membuka aplikasi setelah instal bersih) ada di `manual_test_auth.md` bagian 3.
  Pengingat pertama demo: 14 Des 2026.

### 2026-12-10 — Tugas B.3.7: uji menyeluruh sinkronisasi dan penutupan B.3 (kecuali B.3.H)
- Yang dibuat/diubah:
  - **Dihapus (disetujui):** baris "Sinkronkan (debug)": `sync_debug_tile.dart`,
    `sync_debug_view_model.dart` (+ `.g`), dan pemanggilnya di `settings_screen.dart`.
    `SubscriptionSyncService.sync()` tetap `@visibleForTesting`; kode aplikasi hanya memakai
    `syncAndPull()` lewat `SyncTrigger`.
  - **Test dihapus (13):** `sync_debug_test.dart` (9: 4 teks `syncDebugMessage`, ViewModel
    `isSyncing`, SnackBar Android dan iOS, server mati, hanya tampil di alat debug) dan
    `sync_debug_pull_test.dart` (4: 3 teks pull, ViewModel memakai `syncAndPull`). Cakupannya
    ditanggung `sync_status_view_model_test` (`isSyncing`, `syncNowMessage`, offline),
    `sync_status_tile_test` (SnackBar dan indikator adaptif Android/iOS, server mati), dan
    test service (`SyncReport`). Dua yang belum tertanggung diganti test baru T2 dan T3.
  - **Test baru (7, ditambah 2 dari temuan MTS-06 di bawah):** `subscription_sync_end_to_end_test.dart` (5, baru: dua perangkat + satu
    server palsu, SY-1 + SY-4, SY-6, SY-7, SY-3, SY-8 yang sebelumnya hanya diuji dengan
    "perangkat lain" tiruan di server); `sync_status_view_model_test` › "tombol menarik
    langganan dari server (SY-4)" (T2, pengganti test `syncAndPull` debug);
    `settings_screen_test` › "mode debug: "Sinkronkan sekarang" tepat sekali, tanpa baris
    "Sinkronkan (debug)"" (T3). Tidak ada test lama yang diubah.
  - **Jumlah test:** 1547 lama − 13 dihapus + 7 baru = **1541**, semua lulus; `flutter
    analyze` bersih; build_runner tanpa perubahan lain. Peringatan drift "AppDatabase created
    multiple times" di test dua perangkat sudah ada sejak B.3.4 (dua database in-memory
    terpisah, disengaja).
  - Dokumen: `docs/manual_test_sync.md` (baru: MTS-01 … MTS-13, catatan server sumber
    kebenaran, daftar periksa B.3.H), `acceptance_test_mvp.md` bagian 5 (matriks SY-1 …
    SY-16), `architecture.md` (status 7.4, 7.4.6 dan 7.4.7 batasan, daftar file bagian 2),
    `roadmap.md` (B.3.7, B.3 kecuali B.3.H, B.2.H digabung dengan B.3.H), README (Account flow
    butir 6, bagian Sync; Reflection tidak diubah). `pubspec.yaml`, skema Drift, `android/`,
    `ios/` tidak berubah.
- Keputusan penting dan alasannya (disetujui 10 Des 2026):
  - **`remoteId` dipakai ulang setelah database server dibuat ulang = batasan yang diketahui
    (pilihan a)**, termasuk variasi `last_user_id` dan token lama yang cocok dengan akun baru
    ber-`id` sama. Pemeriksaan `clientRef` tidak ditambahkan karena kasus terburuk (PUT dengan
    version sama, DELETE) sudah merusak data server sebelum jawabannya bisa diperiksa. Aturan
    operasional: hapus hanya dengan `DELETE` (architecture.md 7.4.7).
  - **HP dari B.3.5 yang keluar tanpa `last_user_id`** = batasan yang diketahui: hanya mungkin
    di emulator/Simulator uji. iPhone asli berisi build tahap 1 (dokumen 7.4 di-commit
    sebelum B.2 dimulai; build B.3.x belum pernah dipasang), dan MTS mulai dari data bersih.
  - **B.2.H dan B.3.H digabung**, B.3.H langsung setelah MTA bagian 4. Sebelum build baru
    dipasang, pemilik menghapus data uji 7.4 dan mengisi 4–6 langganan demo (termasuk satu
    trial dan satu tahunan); akun yang pertama masuk di iPhone = akun presentasi, karena
    akun itu menerima semua data tahap 1.
  - **MTS-01 memakai build tahap 1 sungguhan** (`ac04bfc`, commit terakhir sebelum kode B.2.1,
    sama dengan kode di iPhone) di emulator lewat worktree sementara di luar repo.
- Ditunda setelah B.3 (tidak dikerjakan di B.3):
  - tarik layar (pull-to-refresh) di daftar langganan (dipangkas no. 1, roadmap B.3);
  - sinkronisasi saat aplikasi tertutup (butuh package baru);
  - pengaturan, kategori, dan katalog di server;
  - pembatasan sinkronisasi untuk paket Gratis (hanya model bisnis);
  - perlindungan dari database server yang dibuat ulang (butuh GET sebelum PUT/DELETE atau
    perubahan `substrack-api`);
  - HP dari B.3.5 tanpa `last_user_id` (tidak ditangani);
  - ubah email/password/nama tampilan (US-17, P.1);
  - perubahan `substrack-api` apa pun (tidak dibutuhkan B.3).
- Uji manual (10 Des 2026, berjalan; A = emulator Android, B = iOS Simulator iPhone 16,
  `substrack-api` lokal, akun `b37@substrack.test` id 22; perintah terminal oleh agent, layar
  oleh pemilik; pembaca sqlite/prefs/pengingat, pengamat MySQL, dan curl di luar repo). A
  dibersihkan (`pm clear` + uninstall), B di-uninstall. Jam emulator tertinggal ±2 jam 47
  menit dari Mac. Jendela Simulator di Xcode 27 = `DeviceHub.app`:
  1. MTS-01 ✅: build tahap 1 `ac04bfc` (worktree di scratchpad) di A, 4 langganan (Netflix,
     Spotify pengingat 1 hari, Canva trial 95.000, iCloud tahunan pengingat Mati); build
     HEAD dipasang tanpa uninstall → log migrasi "4 langganan ditandai pendingCreate",
     `user_version` 2, 19 kolom lama identik (`diff`), clientRef unik; Daftar b37 → "4
     langganan di HP ini disimpan ke akunmu." sekali; MySQL id 31–34, POST 0,34–0,43 detik
     setelah akun dibuat; pengingat A sama dengan sebelum migrasi; buka ulang tanpa
     pemberitahuan dan tanpa POST.
  2. MTS-02 ✅: B masuk → 4 langganan ditarik, tanpa POST, clientRef/remoteId sama dengan A,
     pengingat isinya sama (ID beda karena ID lokal B, R5). Izin notifikasi iOS lewat banner.
  3. MTS-03 ✅: tambah Disney+, Netflix 65.000, hapus Spotify di A → masing-masing sampai di
     server ±2–3 detik setelah disimpan (debounce); B menarik lewat resume; pengingat kedua HP
     mengikuti (ID Netflix tetap).
  4. MTS-04 ✅: server mati → A tambah YouTube Premium, Disney+ 45.000, hapus Canva tanpa
     pesan; Akun "3 perubahan belum terkirim"; tombol → "Server tidak dapat dihubungi…";
     `remote_version` YouTube kosong (bukan -1). Server menyala → tombol → ketiganya terkirim
     dalam satu putaran (id 36, tanpa duplikat); B sama.
  5. MTS-05 ✅: tanggal Netflix dimundurkan di server (curl, version 2) → B memajukan dan
     mengirim (version 3), A menarik; tanpa pemberitahuan konflik. Jalur "dua HP memajukan
     bersamaan → 409 isi sama" tidak bisa diatur waktunya dari layar (test otomatis).
  6. MTS-06 ❌ → diperbaiki: konflik benar (server menang, B 60.000 version 4, pengingat
     Rp60.000), tetapi SnackBar "Netflix diperbarui dari perangkat lain." tidak terlihat
     karena tombol "Sinkronkan sekarang" memanggil `hideCurrentSnackBar()`. Lihat temuan di
     bawah. Build berisi perbaikan dipasang tanpa menghapus data (`adb install -r`,
     `simctl install`; folder data iOS berpindah, isinya ikut).
  6b. MTS-06 ulang ✅: A 61.000, B 71.000 saat server mati; A lalu B lewat tombol → di B
     "Netflix diperbarui dari perangkat lain." ±4 detik, lalu "Sinkronisasi selesai.";
     server 61.000 version 5 (satu PUT); pengingat B Rp61.000.
  7. MTS-07 ✅ (peran tertukar dari dokumen: B menghapus, A mengubah 65.000): B lalu A lewat
     tombol → di A "YouTube Premium sudah dihapus di perangkat lain." lalu "Sinkronisasi
     selesai."; baris dan pengingat (ID 60) hilang; server id 36 terhapus.
  8. MTS-08 ✅: "Tes Gagal" (tahunan tanpa bulan) disisipkan ke sqlite A → `failed` dengan
     pesan server, Akun "1 langganan gagal disinkronkan" merah, tombol tidak mengubah
     apa pun; diubah lewat form (April) → terkirim lewat debounce (id 37, clientRef sama),
     B menarik; lalu dihapus.
  9. MTS-09 ✅: Keluar di A saat online → tanpa dialog kedua; A 0 langganan, 0 pengingat,
     status sinkron hilang, token hilang, `last_user_id` 22; masuk lagi → 3 baris ditarik
     tanpa POST, pengingat kembali.
  10. MTS-10 ✅ (harga 62.000, bukan 61.000 seperti dokumen): server mati, Keluar di B → dialog
     iOS "Perubahan belum terkirim" / "1 perubahan belum terkirim dan akan hilang bila keluar
     sekarang.", Batal tebal, "Keluar dan hapus" merah; Batal → data utuh; "Keluar dan
     hapus" → B kosong, server tetap 61.000; masuk lagi → 61.000.
  11. MTS-11 ✅: Disney+ 46.000 saat server mati, secret JWT sementara, tutup-buka A → layar
     Masuk "Sesi tidak valid…"; data, `pendingUpdate`, pengingat, `last_user_id` tetap, token
     hilang; server normal, masuk b37 → tanpa dialog, 46.000 terkirim tanpa tombol.
  12. MTS-12 ✅ (diulang dari awal setelah salah input pemilik: percobaan pertama masuk lagi
     sebagai b37, sehingga 47.000 terkirim ke b37 sesuai SY-13; ulang dengan 48.000): 401,
     Daftar `b37lain` → dialog "Masuk dengan akun lain?" → Batal → "Masuk dibatalkan. Data
     akun sebelumnya tetap di HP ini.", data utuh, `last_user_id` 22, b37lain 0 langganan;
     Masuk b37lain → Hapus dan masuk → A kosong, `last_user_id` 23, tidak ada baris 48.000
     di server; Keluar, masuk b37 → tanpa dialog, data b37 ditarik.
  13. MTS-13 ✅: B menambah "Belum Terkirim" saat server mati; agent `DELETE FROM
     subscriptions WHERE user_id = 22` (3 baris, AUTO_INCREMENT tetap 38) → B lalu A sinkron:
     kedua HP dan server hanya berisi "Belum Terkirim" (id 38), pengingat lain hilang.
  - Penutup: akun b37 dan b37lain dihapus lewat MySQL (`DELETE`, langganan ikut); sisa akun
    `b3%` 0, langganan yatim 0; server dan pengamat dihentikan, port 8080 kosong; worktree
    tahap 1 dan token curl dihapus. Kolom Hasil `manual_test_sync.md` diisi pemilik.
- **Temuan MTS-06 dan perbaikannya (disetujui 10 Des 2026):**
  - Penyebab (dipastikan dari kode dan test): `SyncStatusTile` memakai `ScaffoldMessenger`
    akar yang sama dengan SnackBar global `app.dart`. Pemberitahuan SY-6 tampil selama
    putaran, lalu tile menutupnya dengan `hideCurrentSnackBar()` saat menampilkan "Sinkronisasi
    selesai.". Ada sejak B.3.5; pemicu otomatis tidak terdampak. Tidak tertangkap karena
    `app_sync_notices_test` memicu putaran lewat `trigger.syncNow()` langsung dan
    `sync_status_tile_test` memasang tile tanpa SnackBar global.
  - Perbaikan: `lib/ui/settings/widgets/sync_status_tile.dart`, `hideCurrentSnackBar()`
    dihapus (aturan yang sama dengan `app.dart`); pesan tombol antre di belakang
    pemberitahuan.
  - Test baru: `app_sync_notices_test` › "tombol "Sinkronkan sekarang": pemberitahuan dari
    putaran itu tetap tampil, lalu "Sinkronisasi selesai." (SY-6)" (Android dan iOS), aplikasi
    utuh, putaran palsu yang memancarkan pemberitahuan lalu ditahan. Dijalankan dulu dengan
    kode lama: gagal tepat di pemeriksaan "tidak disingkirkan pesan tombol" (kedua varian);
    lulus setelah perbaikan. `pumpApp` di file itu diberi variabel `round` (bawaan sama
    dengan sebelumnya; 3 test lama tidak berubah).
  - Jumlah test: 1541 → **1543**, semua lulus; `flutter analyze` bersih.
  - Centang B.3.7 dan B.3 di roadmap dicabut sampai MTS ulang lulus; dicentang lagi setelah
    MTS-06 ulang sampai MTS-13 lulus (10 Des 2026).
- Commit setelah MTS lulus.
- Catatan untuk sesi berikutnya:
  - Untuk B.3.H: langkah manual dengan "Sinkronkan sekarang" kini menampilkan
    pemberitahuan sinkron lebih dulu, lalu "Sinkronisasi selesai." (perbaikan MTS-06).
  - Sesi B.2.H + B.3.H: ikuti `manual_test_sync.md` bagian 4; jangan menghapus aplikasi di
    iPhone sebelum build baru dipasang (data tahap 1 ikut hilang).

### 2026-12-10 — Tugas B.3.6: Keluar menghapus data (S7), 401 tetap menyimpan, penjaga ganti akun
- Yang dibuat/diubah:
  - Baru: `lib/data/repositories/local_account_data_store.dart` (`unsentCount` = pending +
    failed, `deleteAllSubscriptions` dalam satu transaksi), `lib/data/services/local_account_data.dart`
    (`erase`, `checkSignIn`, `rememberOwner`, `acceptRestored`),
    `lib/ui/auth/view_models/guarded_sign_in.dart`, `lib/ui/auth/widgets/account_switch_dialog.dart`,
    `lib/ui/settings/view_models/sign_out_view_model.dart` (+ `.g`),
    `lib/ui/settings/widgets/sign_out_dialogs.dart`.
  - Diubah: `subscription_sync_service.dart` (`pause`/`resume`, `SyncStop.paused`),
    `sync_prefs.dart` (`last_user_id`, `clearSyncStatus`), `local_subscription_repository.dart`,
    `providers.dart` (+ `.g`), `auth_session_view_model.dart` (sesi dipulihkan hanya untuk
    `last_user_id`; komentar K3 → S7), `login_view_model.dart`, `register_view_model.dart`
    (`switchCancelled`), `login_screen.dart`, `register_screen.dart`, `account_section.dart`,
    `adaptive_dialog_action.dart` (`isDefault`), `sync_status_view_model.dart` dan
    `sync_debug_view_model.dart` (cabang `paused`).
  - Test baru (11 file, 74 test): `local_subscription_repository_account_data_test` (6),
    `sync_prefs_owner_test` (5), `local_account_data_test` (12), `subscription_sync_pause_test`
    (5), `sign_out_view_model_test` (13), `guarded_sign_in_test` (11), `auth_session_owner_test`
    (5), `sign_out_dialogs_test` (6, Android dan iOS), `account_switch_dialog_test` (6, Android
    dan iOS), `adaptive_dialog_action_default_test` (3), `session_expiry_account_switch_test`
    (2, aplikasi utuh). Total 1547: 1473 lama lulus, 2 di antaranya sengaja diubah (di bawah).
  - **Test lama yang diubah (disetujui):**
    1. `app_router_test` › "pengguna lama dengan data di HP…". Sebelumnya: Masuk wajib dulu,
       data tahap 1 tampil setelah masuk, **setelah Keluar baris tetap 1 di database**, masuk lagi
       Spotify tetap tampil (K3). Sekarang, dengan server palsu dan pemicu otomatis menyala:
       Masuk wajib dulu, data tahap 1 tampil **dan terunggah** ke server, setelah Keluar
       **database kosong dan pengingat dibatalkan** sementara server tetap menyimpan, masuk lagi
       Spotify tampil kembali **dari pull** (`remoteId` sama, tanpa POST baru). Semua
       pemeriksaan lama tetap ada kecuali "baris tetap 1", yang dibalik sesuai S7; ada 5
       pemeriksaan baru. `_pumpApp` diberi parameter opsional `httpAdapter`, `notifications`,
       `autoSync` (test lain tidak berubah).
    2. `settings_screen_test` › "Keluar → dialog konfirmasi; Batal …": hanya teks dialog.
    - Tidak diubah: `auth_session_view_model_test` group `signOut` (`AuthSessionNotifier.signOut`
      tetap hanya menghapus sesi), dan `session_expiry_test` › "data langganan di HP tidak
      dihapus (K3)" lulus apa adanya.
  - `architecture.md` bagian 2 (B.3.6), 7.3 (Keluar, 401, pengingat saat belum masuk), 7.4.6
    (pelaksanaan); `manual_test_auth.md` MTA-07, MTA-10, MTA-12(d–e) dan catatan 7.4.7;
    `roadmap.md`. `pubspec.yaml`, skema Drift, `android/`, `ios/` tidak berubah.
- Keputusan penting dan alasannya:
  - **Penahan di `SubscriptionSyncService`, bukan `SyncTrigger`:** semua pemicu (termasuk
    baris debug) berakhir di `syncAndPull`, jadi satu tempat menahan semuanya. `pause` pada
    putaran berjalan berhenti setelah request saat itu, tanpa pull, sehingga pull tidak bisa
    mengisi lagi database yang baru dihapus.
  - **Penjaga menahan sinkronisasi sebelum login:** `RemoteAuthRepository.login` langsung
    menyimpan token, jadi tanpa penahan, pemicu resume saat dialog terbuka sempat bisa
    mengunggah data akun lama ke akun baru.
  - **Akun lain → `erase` juga saat tabel kosong:** status sinkron (`last_synced_at`, penanda
    unggah pertama) masih milik akun sebelumnya setelah 401.
  - **`last_user_id` tidak dihapus saat Keluar** dan sesi yang dipulihkan untuk akun lain
    ditolak (tambahan pemilik, disetujui), dengan adopsi bila `last_user_id` belum ada (HP dari
    B.3.5 yang sudah masuk).
  - **Penyimpangan kecil dari rencana:** kegagalan hapus di `SignOutViewModel` dan
    `GuardedSignIn` ditangkap sebagai `on Exception` (bukan per tipe), karena sumbernya tiga
    pustaka berbeda (Drift, plugin notifikasi, shared_preferences) dan tipe sqlite tidak bisa
    diimpor tanpa package baru. Tidak dibungkam: dicatat ke log, pengguna mendapat pesan, dan
    urutan `erase` menjamin keadaan aman.
  - Uji mutasi (sementara, dikembalikan): tanpa `pause` di penjaga, tanpa `pause` di Keluar,
    tanpa penolakan sesi asing, urutan `cancelAll`/hapus dibalik, dan tanpa pemeriksaan 401
    masing-masing membuat test yang tepat gagal.
- Uji manual (10 Des 2026, emulator Android = A dan iOS Simulator iPhone 16 = B, `substrack-api`
  lokal, akun `b36a`/`b36b@substrack.test`; perintah terminal oleh agent, layar oleh pemilik;
  pembaca sqlite/prefs/pengingat A dan B serta pengamat MySQL di luar repo). Kedua HP
  dibersihkan dulu (`pm clear`, uninstall simulator). iPhone asli yang terhubung lewat Wi-Fi
  tidak dipakai (`flutter run` dengan ID perangkat eksplisit):
  1. SY-11: A daftar b36a, tambah Netflix dan Spotify (terkirim). Keluar → teks baru,
     "Mengirim perubahan…" sekejap, tanpa dialog kedua, layar Masuk. A: 0 baris, pengingat 0,
     tiga kunci status hilang, `last_user_id` 20 tetap, token hilang; server utuh. B masuk b36a
     dan A masuk lagi → keduanya menarik 2 baris `synced` (remoteId 28, 29), tanpa POST baru
     (`MAX(id)` tetap), tanpa pemberitahuan unggah pertama, pengingat A kembali 2.
  2. SY-12 Batal: server mati, Netflix 60000 di A → Keluar → dialog kedua "1 perubahan…",
     Batal tebal, "Keluar dan hapus" merah → Batal: tetap masuk, `pendingUpdate` utuh. Server
     menyala → Sinkronkan sekarang → server 60000 (version 2).
  3. SY-12 Keluar dan hapus: server mati, Spotify 65000 → Keluar dan hapus → A kosong
     (pengingat, status, sesi); server tetap 54990.
  4. iOS (B): kedua dialog dan spinner bergaya iOS, Batal tebal. Setelah server menyala,
     sinkron di B memicu SY-6 ("Netflix diperbarui dari perangkat lain.", B kembali 60000), lalu
     Keluar dengan antrean kosong langsung ke layar Masuk; B kosong, `last_user_id` tetap.
  5. SY-13: A masuk b36a, server mati, Spotify 66000; server dengan secret JWT sementara, tutup
     lalu buka A → layar Masuk "Sesi tidak valid…"; data, `pendingUpdate`, 2 pengingat, dan
     status sinkron tetap. Masuk lagi b36a → tanpa dialog, server 66000 tanpa tombol.
  6. SY-14 Batal (setelah 401 yang sama): Daftar b36b → dialog "Masuk dengan akun lain?" "1
     perubahan…" → Batal → layar Masuk dengan "Masuk dibatalkan…". Masuk b36b → dialog; Home 5
     detik lalu buka lagi (pemicu resume) → dialog tetap → Batal. A utuh, b36b 0 langganan,
     `last_user_id` 20, tanpa token tertinggal.
  6b. SY-14 Hapus dan masuk: iCloud ditambah offline, 401 (secret sementara baru), masuk b36b →
     "1 perubahan" → Hapus dan masuk → Dashboard kosong. A 0 baris, pengingat 0, `last_user_id`
     21; iCloud tidak ada di server sama sekali; data b36a utuh.
  7. SY-14 tanpa antrean: b36b menambah Disney+ (terkirim, id 30), 401 (secret normal), masuk
     b36a → tanpa dialog, hanya Netflix dan Spotify; Disney+ hilang dari A, tetap di b36b, tidak
     terunggah ke b36a; `last_user_id` 20.
  - Akun b36a dan b36b dihapus lewat MySQL (langganan ikut); sisa akun `b36%` 0, langganan
    yatim 0. Server dan sesi `flutter run` dihentikan; port 8080 kosong.
- Catatan untuk sesi berikutnya:
  - **Test widget yang menunggu sinkronisasi atau penghapusan** harus menyelipkan waktu nyata
    (`tester.runAsync`) di antara `pump`: `pumpAndSettle` berhenti begitu tidak ada frame,
    sehingga putaran (Drift, rutinitas harian) tidak selesai. Contoh helper `_letSyncRun` di
    `app_router_test`.
  - Di Simulator, plist preferensi di disk bisa tertinggal beberapa detik dari nilai sebenarnya
    (cfprefsd); baca ulang sebelum menyimpulkan.
  - B.3.7: perangkat yang naik dari B.3.5 **tanpa sesi** (keluar di B.3.5 dengan data tetap,
    K3) tidak punya `last_user_id`, jadi datanya diperlakukan sebagai data tahap 1 dan diunggah
    ke akun yang masuk pertama. Hanya mungkin di perangkat uji; uji manual mulai dari data
    bersih.

### 2026-12-10 — Tugas B.3.5: pemicu sinkronisasi, unggah pertama, status sinkron di Akun
- Yang dibuat/diubah:
  - Baru: `lib/data/services/sync_trigger.dart` (`SyncTrigger`: `syncNow`, `requestSoon`
    debounce 2 detik, `resumed` sekali per menit, `SyncMessage`), `local_change_signal.dart`,
    `sync_prefs.dart`; `lib/data/repositories/sync_status_store.dart` (`SyncStatusStore`,
    `SyncCounts`); `lib/ui/core/auto_sync_provider.dart` (`AutoSync`, `syncMessagesProvider`);
    `lib/ui/settings/view_models/sync_status_view_model.dart` (`SyncStatusViewModel`,
    `SyncNowViewModel`, `lastSyncedLabel`, `syncNowMessage`);
    `lib/ui/settings/widgets/sync_status_tile.dart`.
  - Diubah: `scheduling_subscription_repository.dart` (`onChanged` opsional),
    `local_subscription_repository.dart` (juga `SyncStatusStore`),
    `subscription_sync_service.dart` (`SyncReport.uploaded`), `providers.dart` (+ `.g`),
    `app.dart` (`scaffoldMessengerKey`, `AutoSync`, resume), `account_section.dart`
    ("Sinkronkan sekarang" di antara email dan Keluar), `test/helpers/test_providers.dart`
    (`autoSync`, bawaan `false`).
  - Test baru (11 file, 67 test): `sync_trigger_test` (18, waktu palsu lewat `testWidgets`),
    `sync_prefs_test` (5), `subscription_sync_uploaded_test` (5),
    `subscription_sync_failed_tombstone_test` (1), `scheduling_subscription_repository_signal_test`
    (4), `local_subscription_repository_sync_status_test` (3), `auto_sync_provider_test` (5),
    `test_providers_auto_sync_test` (2), `sync_status_view_model_test` (12),
    `sync_status_tile_test` (9, Android dan iOS), `app_sync_notices_test` (3). Total 1473: 1406
    lama lulus tanpa diubah, 67 baru.
  - `architecture.md` bagian 2, 7.3 (bagian Akun), 7.4.2 (tombstone baris `failed`), 7.4.3
    (pelaksanaan pemicu), 7.4.5 (penanda unggah pertama); `roadmap.md`. `pubspec.yaml`, skema
    Drift, `android/`, `ios/` tidak berubah.
- Keputusan penting dan alasannya:
  - **Pemicu "setelah perubahan" di dalam `SchedulingSubscriptionRepository`** (`onChanged`),
    bukan pembungkus baru: `providers_test` memeriksa `isA<SchedulingSubscriptionRepository>`.
    Kabarnya lewat `LocalChangeSignal` (provider tanpa dependensi), karena repository →
    pemicu langsung melingkar (pemicu → petugas sinkronisasi → rutinitas harian → repository).
  - **Pemicu sesi di `AutoSync`, bukan di `AuthSessionNotifier`:** test container lama
    `session_expiry_test` memeriksa daftar request persis.
  - **Jumlah belum terkirim/gagal lewat interface baru `SyncStatusStore`**, karena
    `_AlwaysRefreshedStore` di test lama mengimplementasikan `SubscriptionSyncStore`.
    **Status sinkron di `SyncPrefs`**, bukan `SettingsService`, karena `FakeSettingsService`
    mengimplementasikan `SettingsService`.
  - **Batas resume (tambahan pemilik):** dihitung dari putaran terakhir oleh pemicu mana pun,
    dan **putaran yang berhenti menghapus catatannya**, jadi resume berikutnya selalu berjalan.
    Pilihan awal "hanya dari putaran tuntas" masih bisa menahan perubahan yang gagal terkirim
    10 detik setelah putaran tuntas sampai satu menit; ditemukan saat menulis test.
  - **`SyncTrigger.dispose` sinkron:** `await` penutupan stream menggantung di dalam waktu
    palsu `testWidgets`, dan tidak ada yang bergantung padanya.
  - **Waktu palsu lewat `testWidgets`**, bukan `fakeAsync` langsung: `flutter_test` tidak
    mengekspor `fake_async`, dan mengimpornya memicu lint `depend_on_referenced_packages`
    (paket tidak ada di pubspec). `testWidgets` berjalan di FakeAsync; jam `SyncTrigger` diisi
    `tester.binding.clock`.
  - Putaran dari baris debug tidak memperbarui "Terakhir disinkronkan" (melewati
    `SyncTrigger`); baris debug dipertahankan sampai B.3.7.
- Uji manual (10 Des 2026, emulator Android = A dan iOS Simulator iPhone 16 = B, `substrack-api`
  lokal, akun khusus `b35@substrack.test`; perintah terminal oleh agent, layar oleh pemilik;
  skrip pembaca/penulis sqlite emulator, pengamat MySQL, dan "perangkat lain" (curl) di luar
  repo). Data kedua HP dibersihkan dulu (`pm clear`, uninstall simulator). Tombol debug tidak
  dipakai:
  1. SY-2: 3 baris `pendingCreate` dimasukkan ke sqlite A, lalu daftar b35 di A → "3 langganan
     di HP ini disimpan ke akunmu."; ketiga POST di server 0,33–0,39 detik setelah akun
     dibuat (pemicu setelah daftar, bukan tombol). 1b: tutup lalu buka A → tanpa
     pemberitahuan, tanpa POST, `last_synced_at` maju.
  2. Masuk b35 di B → 3 langganan ditarik sendiri, tanpa pemberitahuan (N = 0), tanpa POST.
  3. Debounce: percobaan pertama (tambah Netflix) terkirim lewat **pemicu resume**, karena
     dialog izin notifikasi Android (setelah `pm clear`) dihitung sebagai resume; POST 0,49
     detik setelah dialog ditutup. Diulang dengan mengubah harga tanpa dialog: jeda dari
     perubahan terlihat di database A sampai PUT di server **1,94 detik**.
  4. Resume di B < 1 menit sejak putaran terakhir → dilewati (harga tetap, jam tetap); > 1
     menit → 61000 ditarik.
  5. Ubah Lama Spotify di server, tutup lalu buka B → ditarik saat dibuka.
  6. Server mati: ubah Lama iCloud di A → tanpa pesan (simpan, debounce, resume); Akun "1
     perubahan belum terkirim"; tombol → "Server tidak dapat dihubungi…". Server menyala,
     tombol → "Sinkronisasi selesai.", angka hilang, server 16000.
  7. SY-6: Netflix diubah di server lalu di A tanpa keluar → SnackBar "Netflix diperbarui dari
     perangkat lain." di layar detail (bukan Pengaturan); A dan server 65000.
  8. SY-7: Lama Spotify dihapus di server lalu diubah di A → "Lama Spotify sudah dihapus di
     perangkat lain.", detail menjadi tidak ditemukan, pengingatnya hilang, pengingat lain tetap.
  9. SY-8: baris tahunan tanpa bulan tagihan dimasukkan ke sqlite A → saat dibuka "1
     langganan gagal disinkronkan" merah tanpa pesan error; dihapus → baris gagal hilang.
  - Akun b35 dan langganannya dihapus lewat MySQL; sisa akun `b3%` 0, langganan yatim 0;
    server dihentikan, port 8080 kosong.
- Koreksi rencana: menghapus baris `failed` yang pernah dicoba POST **tidak** langsung
  dihapus, melainkan menjadi tombstone singkat, karena 400 tidak melepas penanda -1. Server
  memeriksa aturan sebelum `clientRef`, jadi 400 tidak menjamin baris itu belum pernah
  tersimpan. Putaran berikutnya mengirim POST ulang, dijawab 400, lalu tombstone dibuang.
  Selama itu Akun menampilkan "1 perubahan belum terkirim" (sekitar 2 detik bila online).
  Sesuai rancangan B.3.3; dikunci dengan `subscription_sync_failed_tombstone_test.dart` dan
  dicatat di architecture.md 7.4.2.
- Catatan untuk sesi berikutnya:
  - **B.3.6 wajib mengosongkan `last_synced_at`, `initial_upload_done`, dan
    `initial_upload_count`** (`SyncPrefs`) saat Keluar dan saat penjaga ganti akun membersihkan
    data, supaya akun berikutnya tidak melihat status akun sebelumnya (waktu sinkron, atau
    pemberitahuan unggah pertama yang tidak muncul).
  - **Celah ganti akun sekarang aktif otomatis** sampai B.3.6: perangkat yang masih menyimpan
    data akun lain mengunggahnya saat akun baru masuk, tanpa tombol. Uji manual selalu mulai
    dari data bersih.
  - Jam emulator Android sempat tertinggal sekitar 2 jam 32 menit dari Mac; "Terakhir
    disinkronkan" memakai jam perangkat. Ukur selisihnya sebelum membandingkan waktu.
  - Dialog izin notifikasi Android dan panel notifikasi memicu resume. Untuk menguji
    debounce secara manual, pastikan izin sudah diberikan.
  - `information_schema.TABLES.AUTO_INCREMENT` MySQL bisa basi (cache statistik); pakai
    `MAX(id)` atau `SHOW CREATE TABLE`.

### 2026-12-10 — Tugas B.3.4: pull, penggabungan, dan rescheduleAll
- Yang dibuat/diubah:
  - `lib/data/repositories/subscription_sync_store.dart`: `applyServerList` dan `PullResult`.
  - `lib/data/repositories/local_subscription_repository.dart`: `applyServerList` dalam satu
    transaksi Drift (tabel kasus di architecture.md 7.4.3).
  - `lib/data/services/subscription_sync_service.dart`: `syncAndPull()` (push → pull →
    `rescheduleAll`); `sync()` tetap push saja dan ditandai `@visibleForTesting`; pemeriksaan
    `id`/`clientRef` ganda; satu ulangan untuk baris basi (K2); `SyncReport.pulled`,
    `removedByPull`, `refreshedAfterPull`.
  - Pengaturan (debug): `sync_debug_view_model.dart` memakai `syncAndPull()` dan menambah
    "· ditarik N · dihapus M" bila > 0; subjudul `sync_debug_tile.dart` menjadi "Debug: kirim dan
    tarik perubahan".
  - Test: `fake_subscription_server.dart` hanya ditambah helper (`addOnServer`,
    `deleteOnServer`, `recreateDatabase`, `listResponse`); `sync_dtos.dart` (baru);
    `local_subscription_repository_pull_test.dart` (19), `subscription_sync_pull_test.dart`
    (24), `subscription_sync_pull_concurrency_test.dart` (5),
    `subscription_sync_two_devices_test.dart` (4), `fake_subscription_server_pull_test.dart`
    (3), `sync_debug_pull_test.dart` (4). Total 1406: 1347 lama lulus tanpa diubah, 59 baru.
  - `architecture.md` bagian 2, 7.4.3 (pelaksanaan pull, pengaman SY-16, catatan SY-9/SY-6),
    7.4.7 (jangan membuat ulang database server); `requirements.md` SY-9 (satu kalimat SY-6);
    `roadmap.md`. `pubspec.yaml`, skema Drift, `android/`, `ios/` tidak berubah.
- Keputusan penting dan alasannya:
  - **`sync()` tetap push saja** (K1): test B.3.3 memeriksa daftar request persis, jadi pull
    tidak bisa masuk ke `sync()` tanpa mengubah test lama. Kode aplikasi hanya memakai
    `syncAndPull()`.
  - **Satu transaksi untuk seluruh daftar:** baris lokal dibaca ulang di dalam transaksi; pull
    hanya menulis baris yang masih `synced`. Uji mutasi: mematikan pemeriksaan itu membuat 4
    test gagal (2 repository, 2 konkurensi).
  - **Rutinitas harian pada baris tarikan** (K2): baris yang dimajukan menjadi `pendingUpdate`
    dan putaran diulang sekali per panggilan.
  - **Pengaman SY-16:** daftar ditolak seluruhnya bila status bukan 200, body bukan array, JSON
    rusak, satu item tidak valid (B.3.2), atau ada `id`/`clientRef` ganda (baru). Tidak ada
    batas persentase, karena bertentangan dengan SY-16.
  - Baris server dengan kategori/katalog tak dikenal, atau `clientRef` yang dipakai baris lokal
    lain, dilewati dan dicatat di log; `remoteId` sama dengan `clientRef` beda diperlakukan
    sebagai dua langganan berbeda.
- Uji manual (10 Des 2026, emulator Android = A dan iOS Simulator iPhone 16 = B, `substrack-api`
  lokal, akun khusus `b34@substrack.test`; perintah terminal oleh agent, layar oleh pemilik;
  pembaca sqlite kedua HP dan skrip MySQL ada di luar repo). Data lama kedua HP sengaja
  dibiarkan (keputusan pemilik):
  1. Persiapan: A daftar, B masuk. A sinkron → "dihapus 6" (6 baris `synced` milik akun b33 yang
     sudah dihapus); B sinkron → Tes B32 IOS (pending sejak B.3.2) terunggah; A sinkron →
     "ditarik 1", ID lokal baru 12 (bukan 1–9).
  2. Tambah Netflix di A → B "ditarik 1"; ID jadwal Tes B32 IOS di B tetap.
  3. Ubah di B (Netflix Premium, 65.000) → A "ditarik 1"; ID lokal A tetap 13, ID jadwal tetap,
     judul pengingat ikut nama baru; server version 1.
  4. Hapus Tes B32 IOS di A → B "dihapus 1"; jadwalnya hilang, jadwal Netflix Premium tetap.
  5. Data basi: agent memundurkan tanggal di server ke 2026-11-20 lewat curl (version 2) → B
     "Terkirim 1 · … · ditarik 1 · dihapus 0", tampil 20 Des; server 2026-12-20 version 3. A
     "Terkirim 0 · gagal 0 · konflik 0" tanpa pemberitahuan, version 3 (SY-5).
  6. Server mati: ubah di B 70.000 tanpa error; sinkron di A dan B → "Server tidak dapat
     dihubungi…", tidak ada yang terhapus, B `pendingUpdate`. Server menyala: B "Terkirim 1", A
     "ditarik 1"; version 4.
  7. SY-16: Spotify ditambah di A dan ditarik B; "Belum Terkirim" ditambah di B tanpa sinkron;
     agent menghapus semua langganan akun b34 di MySQL (akun tetap) → B "Terkirim 1 · … ·
     ditarik 0 · dihapus 2", jadwal B hanya 40 (20 dan 30 hilang); A "ditarik 1 · dihapus 2";
     kedua HP dan MySQL hanya berisi Belum Terkirim.
  - Akun b34 dihapus lewat MySQL (langganan ikut, ON DELETE CASCADE); sisa akun `b3%` 0,
    langganan yatim 0. Server yang dijalankan agent dihentikan; port 8080 kosong.
- Catatan untuk sesi berikutnya:
  - **Risiko untuk B.3.7: `remoteId` yang dipakai ulang setelah database server dibuat ulang**
    (`DROP`/`TRUNCATE`/database baru, AUTO_INCREMENT kembali ke 1). Pull sudah menanganinya
    untuk baris `synced` (`clientRef` beda → dianggap langganan lain). Push belum: baris
    `pendingUpdate`/`pendingDelete` dengan `remoteId` lama bisa mengirim PUT/DELETE ke langganan
    lain milik akun yang sama, dan POST yang mendapat `remoteId` yang masih dipegang baris
    `synced` lain di HP akan melanggar indeks unik `remote_id`. Catatan "jangan membuat ulang
    database server setelah ada data" sudah ada di architecture.md 7.4.7. `DELETE` biasa (seperti
    skenario 7) tidak memicu masalah ini.
  - **Data akun lain di HP:** skenario 1 memperlihatkan celah yang ditutup B.3.6. Baris
    `synced` milik akun yang sudah dihapus terhapus saat akun lain sinkron, dan baris pending
    terunggah ke akun baru. Penjaga ganti akun (`lastUserId`) wajib ada di B.3.6.
  - **B.3.5:** pemicu memakai `syncAndPull()`, bukan `sync()`.

### 2026-12-10 — Tugas B.3.3: SubscriptionSyncService (push)
- Yang dibuat/diubah:
  - `lib/data/services/subscription_sync_service.dart`: satu putaran push (POST, PUT, DELETE,
    POST+DELETE untuk tombstone ber-penanda -1), konflik 409 (7.4.4), 404 → hapus menang,
    400 → `failed`; satu putaran pada satu waktu dengan "ulangi sekali"; `SyncReport` dan
    `Stream<SyncNotice>`. Tanpa pull (B.3.4), tanpa pemicu otomatis (B.3.5), Keluar tidak
    berubah (B.3.6).
  - `lib/data/repositories/subscription_sync_store.dart` (interface) dan
    `local_subscription_repository.dart` (implementasi, semua tulisan dalam transaksi R7;
    `delete` membuat tombstone juga untuk `remoteVersion = -1`).
  - `lib/data/services/sync_content.dart`: `hasSameContent` (15 kolom data; nama lewat
    `javaTrim`, sama dengan `String.trim()` server) dan `javaTrim`.
  - `lib/data/database/sync_state.dart`: `unconfirmedCreateVersion = -1`.
  - `lib/data/api/api_error.dart`, `subscription_api_failure.dart`: `requestNotSent` (di luar
    daftar file rencana awal; perlu untuk penyempurnaan penanda -1 yang diminta pemilik).
  - `lib/data/providers.dart`: `subscriptionApiProvider`, `subscriptionSyncStoreProvider`,
    `subscriptionSyncServiceProvider` (keepAlive).
  - Pengaturan (debug): `sync_debug_view_model.dart` + `sync_debug_tile.dart`, baris
    "Sinkronkan (debug)" dengan teks "Terkirim N · gagal M · konflik K" dan pemberitahuan.
  - Test: `fake_subscription_server.dart` (server palsu dengan `hold` untuk R7),
    `fake_subscription_server_test.dart`, `api_error_request_not_sent_test.dart`,
    `local_subscription_repository_sync_store_test.dart`, `sync_content_test.dart`,
    `subscription_sync_service_test.dart`, `subscription_sync_concurrency_test.dart`,
    `sync_providers_test.dart`, `sync_debug_test.dart`. Total 1347: 1254 lama lulus tanpa
    diubah, 93 baru.
  - `architecture.md` bagian 2, 7.4.2, 7.4.3, 7.4.4; `roadmap.md`. `pubspec.yaml`, skema
    Drift, `android/`, `ios/` tidak berubah.
- Keputusan penting dan alasannya:
  - **Penanda `remoteVersion = -1`** (disetujui): POST terkirim tetapi jawabannya belum
    diterima. Baris itu, bila dihapus, menjadi tombstone (POST ulang dengan `clientRef` sama
    lalu DELETE), supaya baris yang mungkin sudah tersimpan di server tidak tertinggal di
    sana. Skema v2 tidak punya CHECK pada `remote_version` (diperiksa). -1 tidak pernah
    dikirim ke server (diuji).
  - **`requestNotSent`:** Dio 5.11.1 bisa membedakannya dengan andal (`connectionTimeout` dan
    `connectionError` + `SocketException` terjadi di `openUrl`, sebelum request ditulis), jadi
    penanda dikembalikan ke null pada kasus itu; baris yang dibuat lalu dihapus saat offline
    tetap dihapus langsung. Rincian di architecture.md 7.4.2.
  - **Perubahan pengguna menang** bila terjadi bersamaan dengan penyelesaian 409 isi beda
    (disetujui); dicatat di log dan architecture.md 7.4.4 no. 6.
  - Perbandingan R7 memakai isi baris persis + `syncState`, bukan `updatedAt` (resolusi
    detik). Uji mutasi: mematikan perbandingan membuat 5 dari 8 test konkurensi gagal.
  - "konflik" di baris debug = 409 isi beda (server menang); 409 isi sama dihitung
    "terkirim".
- Uji manual (10 Des 2026, emulator Android, `substrack-api` lokal, akun khusus
  `b33@substrack.test`; perintah terminal dijalankan agent, layar oleh pemilik). Skrip
  "perangkat lain" (curl) dan pembaca sqlite emulator ada di luar repo:
  1. Unggah pertama: 8 baris lama `pendingCreate` → "Terkirim 8 · gagal 0"; MySQL 8 baris
     version 0, clientRef 22 karakter; emulator `synced`, `remoteId` cocok.
  2. Ubah Netflix 60.000 → server version 1, emulator `remoteVersion` 1.
  3. Server mengubah Spotify 99.000, HP mengubah 150.000 → "Terkirim 0 · gagal 0" + "Spotify
     diperbarui dari perangkat lain."; HP 99.000 version 1; pengingat ikut 99.000 (SY-6).
  4. Server mengubah lalu mengembalikan harga Netflix (version 3, isi sama), HP simpan tanpa
     perubahan → "Terkirim 1 · gagal 0 · konflik 0", tanpa pemberitahuan; HP version 3 (SY-5).
  5. Server menghapus Canva Pro, HP mengubahnya → "Canva Pro sudah dihapus di perangkat
     lain."; baris dan pengingat 41/42 hilang, pengingat lain tetap (SY-7).
  6. Hapus Tes B32 di HP → DELETE; baris 19 hilang dari MySQL, tombstone terhapus.
  7. Mode pesawat (`Network is unreachable`): tambah "Uji Offline" lalu sinkron → pesan
     "Server tidak dapat dihubungi…", baris `pendingCreate` dengan `remoteVersion` NULL
     (bukan -1); dihapus saat offline → hilang total tanpa tombstone; setelah online,
     sinkron "Terkirim 0" dan AUTO_INCREMENT server tetap 20 (tidak ada POST).
  8. 401 (server dijalankan ulang dengan JWT secret sementara lewat variabel lingkungan,
     `.env` tidak diubah): ubah Uji b31 25.000 saat server normal, lalu sinkron saat secret
     sementara → keluar ke layar Masuk; Uji b31 tetap 25.000 `pendingUpdate`, server tetap
     23.232. Server normal lagi, masuk, sinkron → "Terkirim 1 · gagal 0 · konflik 0"; server
     25.000 version 1.
  - Akun uji dan 6 langganannya dihapus lewat MySQL; sisa akun 0, langganan yatim 0. Server
    `substrack-api` sekarang berjalan dari terminal agent dengan `.env` normal.
- Catatan untuk sesi berikutnya:
  - **Uji 401 saat sinkron:** server dengan secret sementara harus dinyalakan *setelah*
    aplikasi terbuka dan sudah masuk. Kalau aplikasi dibuka saat secret sudah beda,
    `/auth/me` saat start (B.2.8) langsung mengeluarkan pengguna sebelum sinkron.
  - **Server tidak menaikkan `version` untuk PUT yang isinya sama** (JPA tidak menulis apa
    pun). Untuk membuat "409 isi sama" secara live, ubah lalu kembalikan nilainya di server.
    `touchOnServer` di server palsu tetap menaikkan version, untuk mensimulasikan hasil akhir
    SY-5.
  - Satu run awal `flutter test` sempat "+1157 -1": penyebabnya file sumber diubah agent saat
    test masih dikompilasi, bukan test yang kadang gagal. 20 run file sinkronisasi dan 15 run
    penuh setelahnya lulus semua. Jangan mengubah file saat test berjalan.
  - **B.3.4:** pull memakai `SubscriptionSyncStore` (tambah method) dengan pemeriksaan
    `syncState` yang sama di transaksi; `rescheduleAll` sekali di akhir putaran sudah ada.
  - **B.3.5:** SnackBar global berlangganan `SubscriptionSyncService.notices`; baris debug
    diganti "Sinkronkan sekarang".

### 2026-12-10 — Tugas B.3.2: SubscriptionDto dan SubscriptionApi
- Yang dibuat/diubah:
  - `lib/data/api/subscription_dto.dart`: `SubscriptionDto` (JSON manual, S9). `fromJson`
    ketat: kunci hilang (juga kunci yang boleh null), tipe salah (`"54990"`, `54990.0`), enum
    tidak dikenal atau huruf kecil, tanggal yang tidak ada atau berjam → `FormatException`;
    kunci tambahan (`createdAt`, `updatedAt`) diabaikan. `toCreateJson` (`clientRef` + 15
    kolom data) dan `toUpdateJson` (15 kolom + `version`) selalu mengirim semua kunci termasuk
    `null` (R4 no. 5) dan enum huruf besar lewat `switch` eksplisit (R4 no. 6).
    `fromRow`/`toCompanion` untuk B.3.3/B.3.4 (`syncState` tidak diisi).
  - `lib/data/api/subscription_api_failure.dart`: `sealed SubscriptionApiFailure` dari
    pasangan status + `code`: `RemoteNotFound` (404 `SUBSCRIPTION_NOT_FOUND`), `RemoteConflict`
    (409 `SUBSCRIPTION_CONFLICT`), `RemoteRejected` (400 `VALIDATION` + `errors`),
    `RemoteSessionExpired` (401 `UNAUTHORIZED`), `RemoteUnreachable`, `RemoteServerError`
    (5xx), `RemoteUnexpected` (sisanya).
  - `lib/data/api/subscription_api.dart`: `fetchAll`, `fetchOne`, `create` (201 →
    `created: true`, 200 → `false`), `update`, `delete` (204). Status 2xx lain, body yang
    tidak sesuai kontrak, `id`/`clientRef` jawaban yang beda dengan yang diminta →
    `RemoteUnexpected`.
  - Test: `test/fakes/subscription_examples.dart` (salinan `SubscriptionExamples.java`),
    `test/fakes/subscription_server_rules.dart` (salinan aturan server; sumber dan hash
    commit `substrack-api` `8a3779d` di atas kedua file), `subscription_dto_test.dart` (39),
    `subscription_api_test.dart` (97), `subscription_server_rules_test.dart` (26). Total
    1254: 1092 lama lulus tanpa diubah, 162 baru.
  - `roadmap.md` (catatan `fetchOne`), `architecture.md` bagian 2 (daftar file B.3.2).
    `providers.dart`, Drift, repository, ViewModel, UI, `pubspec.yaml`, `android/`, `ios/`
    tidak berubah.
- Keputusan penting dan alasannya:
  - **`fetchOne` ditambahkan** (di luar daftar roadmap, disetujui 10 Des 2026): langkah 1
    penanganan 409 (architecture.md 7.4.4) perlu membaca isi server satu baris.
  - Provider `subscriptionApiProvider` ditunda ke B.3.3, tempat ia pertama kali dipakai.
  - Pencocokan **status + `code`**, bukan status saja: `RemoteNotFound` akan menghapus baris
    lokal di B.3.3, jadi 404 tanpa `code` (HTML proxy, alamat salah) menjadi
    `RemoteUnexpected`. 400 `MALFORMED_REQUEST` juga `RemoteUnexpected` (bug kirim, bukan
    data pengguna), bukan `failed`.
  - **Satu item rusak menolak seluruh daftar** `fetchAll`: daftar sebagian akan membuat pull
    (B.3.4) menghapus baris `synced` yang "hilang" (7.4.7).
  - Sebelum mengunci aturan ketat `fromJson`, serialisasi server diperiksa (atas permintaan
    pemilik): harga `int`/`Integer` di entity, DTO, dan kolom `INT` (`Subscription.java:52,
    100`, `SubscriptionResponse`, `V1__init.sql:63, 77`), tanggal `LocalDate` → `"YYYY-MM-DD"`
    (dikunci test server `SubscriptionCreateTest`), konfigurasi Jackson di `application.yml`
    hanya untuk membaca request; tidak ada pengaturan inklusi, jadi null tetap ditulis.
    Bukan BigDecimal, jadi `54990.0` aman ditolak.
  - Salinan aturan server di `test/fakes/` (disetujui): dicek terhadap keempat contoh server
    dan pelanggaran yang sudah diketahui; dipakai ulang server palsu B.3.3/B.3.7. Bila
    `substrack-api` berubah, bandingkan ulang dengan file sumber yang tertulis di atas file.
- Uji live (10 Des 2026, `substrack-api` lokal di `localhost:8080`, skrip sementara di luar
  repo memakai `SubscriptionApi` asli dengan akun khusus `b32@substrack.test`; dijalankan
  agent, server dinyalakan dan dimatikan pemilik):
  - create: GET awal kosong; POST Netflix → 201 (id 9, version 0); POST ulang clientRef sama
    → 200, id sama, harga tetap 54990 walau request membawa 99999 (SY-3); POST iCloud
    pengingat mati → `reminderDaysBefore` null; POST Canva TRIAL; GET daftar 3; GET satu sama
    dengan jawaban POST; PUT harga 65000 → version 1; PUT version lama → `RemoteConflict`;
    POST mingguan + pengingat 7 → `RemoteRejected` dengan pesan server; token palsu →
    `RemoteSessionExpired` dan token dilaporkan ke `SessionRejectionSignal`.
  - Database (kredensial dari `.env` lewat `MYSQL_PWD`, tidak pernah dicetak, seperti
    `scripts/demo.sh`): tepat 3 baris (Netflix sekali, tanpa "Tes Mingguan"); enum huruf
    besar; `billing_month` NULL; clientRef 22 karakter; Netflix 65000 version 1; iCloud
    `reminder_days_before` NULL; Canva TRIAL dengan tanggal trial dan harga setelah trial;
    tanggal tidak bergeser.
  - cleanup: DELETE ketiganya → 204; DELETE, PUT, dan GET ke id yang sudah dihapus →
    `RemoteNotFound`; daftar kosong. Akun uji dihapus lewat MySQL (1 baris); sisa akun dan
    langganannya 0.
  - unreachable (server dimatikan pemilik, `curl` health gagal tersambung): GET dan POST →
    `RemoteUnreachable(connectionError)`.
- Smoke test (pemilik, emulator Android dan iOS Simulator): masuk, tambah langganan, daftar
  dan Dashboard normal.
- Catatan untuk sesi berikutnya:
  - **B.3.3:** buat `subscriptionApiProvider` (keepAlive, dari `apiClientProvider`).
    `RemoteConflict` → `fetchOne` lalu bandingkan isi (7.4.4); perbandingan "isi sama" perlu
    fungsi tersendiri (tanpa `remoteId`, `version`, `clientRef`), bukan `==` DTO yang ikut
    membandingkan `version`. Setelah POST/PUT berhasil, simpan isi jawaban server
    (`toCompanion`), bukan isi lokal (R4 no. 7).
  - `create` 200 mengembalikan isi yang tersimpan di server; bila beda dengan isi lokal →
    `pendingUpdate` lalu PUT (7.4.3).
  - Server palsu B.3.3/B.3.7 bisa memakai `serverRuleViolations` untuk menjawab 400.

### 2026-12-10 — Tugas B.3.1: migrasi Drift v2 dan penandaan sinkron
- Yang dibuat/diubah:
  - Commit terpisah `4688bc1` (sudah di-push): `build.yaml` (daftar database untuk
    `make-migrations`) dan `drift_schemas/app_database/drift_schema_v1.json`, dibuat sebelum
    `tables.dart` diubah. build_runner dengan dan tanpa `build.yaml` menghasilkan kode yang
    sama.
  - `tables.dart`: kolom `clientRef` (NOT NULL, `clientDefault`), `remoteVersion`,
    `syncState` (default `pendingCreate`, CHECK nilai enum seperti kolom enum lain),
    `syncError`; indeks unik `subscriptions_client_ref`. Baru: `sync_state.dart`,
    `client_ref.dart`. `app_database.dart`: `schemaVersion` 2, `onUpgrade` (architecture.md
    7.4.2). Generate: `app_database.g.dart`, `app_database.steps.dart`,
    `drift_schema_v2.json`, `test/drift/app_database/generated/`.
  - `local_subscription_repository.dart`: add → `pendingCreate` + clientRef; update →
    `pendingUpdate` (tetap `pendingCreate` bila belum terkirim; `failed` kembali pending,
    `syncError` dikosongkan); delete baris ber-`remoteId` → tombstone `pendingDelete`, tanpa
    `remoteId` → hapus langsung; tombstone disembunyikan dari `watchAll`/`getById` dan
    `update` padanya = `StateError`.
  - Model domain, `SubscriptionRepository`, `SchedulingSubscriptionRepository`, ViewModel, UI,
    `pubspec.yaml`, `android/`, `ios/` tidak berubah.
  - Test baru (30): `migration_test.dart` (validasi skema 1→2; data v1 bulanan/tahunan/
    trial/paused/cancelled/mingguan/triwulanan/pengingat mati/tanpa kategori/katalog/trial
    terkonversi: 19 kolom lama identik, semua `pendingCreate`, clientRef unik 22 karakter,
    indeks unik; database kosong; **gagal di tengah**), `client_ref_test.dart`,
    `seed_ids_test.dart` (R4 no. 9), `local_subscription_repository_sync_test.dart` (status
    per operasi; pengingat dibatalkan walau baris masih tombstone; `rescheduleAll` tidak
    menjadwalkan tombstone). Total 1092: 1062 lama lulus tanpa diubah, 30 baru.
- Keputusan penting dan alasannya:
  - K1: `clientRef` NOT NULL lewat `alterTable` (bukan kolom nullable lewat `ADD COLUMN`),
    seluruh migrasi dalam satu transaksi bersama `user_version`. Drift tidak membungkus
    `onUpgrade` dalam transaksi; tanpa itu migrasi yang gagal di tengah membuat database tidak
    bisa dibuka lagi.
  - Test "gagal di tengah" memakai trigger SQLite `BEFORE UPDATE` yang ikut dipasang ulang
    oleh `alterTable` lalu menggagalkan langkah 2 (setelah tabel dibangun ulang). Hasil:
    `user_version` 1, tanpa `client_ref`, tanpa tabel sementara, data identik; setelah trigger
    dibuang migrasi berhasil. Dibuktikan bermakna: tanpa `transaction` test ini gagal (kolom
    `client_ref` tertinggal dengan versi 1).
  - Template data-integrity bawaan generator diganti test sendiri, karena clientRef acak tidak
    bisa dicocokkan dengan daftar baris yang diharapkan.
  - **Di luar rencana (disetujui pemilik 10 Des 2026):** kolom `syncState` diberi CHECK
    `sync_state IN ('synced', 'pendingCreate', 'pendingUpdate', 'pendingDelete', 'failed')`.
    Alasan: sama dengan pola kolom enum lain di tabel ini (`billing_period`, `status`);
    `textEnum` hanya memetakan nilai di Dart, jadi tanpa CHECK nilai salah yang ditulis lewat
    SQL mentah (migrasi atau petugas sinkronisasi B.3.3) baru ketahuan sebagai error saat
    dibaca. Dengan CHECK, penulisan itu langsung ditolak. Tidak mengubah perilaku untuk data
    yang ditulis repository; ikut divalidasi test skema 1→2.
- Uji manual (emulator Android, 10 Des 2026; perintah terminal oleh agent, layar oleh
  pemilik): database lama di emulator (v1, 1 langganan) dipertahankan; build v1 dari worktree
  `4688bc1` dipasang tanpa uninstall, pemilik menambah data (bulanan, trial, tahunan, trial
  dibatalkan, pengingat mati tanpa kategori; total 7). Database disalin hanya setelah
  `am force-stop` (tidak ada file `-wal`/`-shm`): `user_version` 1, 19 kolom. Build B.3.1
  dipasang tanpa uninstall → logcat `SubsTrack: migrasi database v1 → v2 selesai, 7
  langganan ditandai pendingCreate`; salinan sesudahnya `user_version` 2, 23 kolom, 19 kolom
  lama dan tabel kategori/katalog identik (`diff`), clientRef unik 22 karakter, indeks unik
  ada, `integrity_check` ok, `foreign_key_check` kosong. Dibuka ulang: log migrasi tidak
  muncul lagi. Pemilik mencocokkan Dashboard, daftar, detail trial, dan daftar notifikasi
  terjadwal dengan screenshot v1: sama. Tambah/ubah/hapus: baru `pendingCreate` dengan
  clientRef baru, yang diubah tetap `pendingCreate` dengan clientRef sama, yang dihapus
  hilang dari tabel (belum punya `remoteId`). Tombstone hanya teruji otomatis sampai B.3.3.
- Catatan uji: katalog (US-03, R2.2) belum ada di UI, jadi `catalogServiceId` tidak bisa
  diisi lewat layar; nilai itu diuji di `migration_test.dart`. Netflix tanpa kategori di uji
  manual karena kategori memang tidak dipilih (bukan cacat).
- Catatan untuk sesi berikutnya:
  - **B.3.3:** baris `pendingCreate` yang POST-nya mungkin sudah sampai ke server tetapi
    jawabannya hilang (`remoteId` masih null), lalu dihapus pengguna, langsung terhapus di HP
    (aturan 7.4.2). Pull berikutnya bisa memunculkannya kembali dari server. Perlu ditangani
    di B.3.3, misalnya baris yang pernah dicoba POST tidak dihapus langsung tetapi dikirim
    ulang dengan clientRef yang sama (server menjawab 200 dengan `remoteId`), lalu DELETE.
  - B.3.3 butuh method repository untuk membaca baris pending dan menandai `synced`; belum
    dibuat di B.3.1.
  - `lib/data/providers.g.dart` sudah basi sejak B.2.8 (`e9dda2d`): build_runner selalu
    mengganti `_$apiClientHash`. Tidak di-commit di B.3.1 karena di luar tugas; sebaiknya
    di-commit tersendiri.
  - Skema berubah lagi → `schemaVersion` 3, build_runner, `make-migrations`, `from2To3`,
    test data (architecture.md bagian 2, "Tambahan Tahap 2 (B.3.1)").

### 2026-12-10 — Tugas 7.4: uji di perangkat asli (ditutup)
- Yang dibuat/diubah (dokumen saja, tanpa kode): `manual_test_reminders.md` putaran 8 (B9 ✅),
  `acceptance_test_mvp.md` (US-04 AC5 ◐ → ✅, ringkasan Putaran B), `roadmap.md` (7.4 dan
  (a)–(d) dicentang; (e) opsional tidak dikerjakan), entri ini.
- Hasil B9: notifikasi "Tagihan Tes BR07 3 hari lagi" — "Rp10.000 akan ditagih pada 13 Des
  2026." tampil di layar kunci iPhone asli (build release) 10 Des 2026 sekitar pukul 09.00,
  saat aplikasi tertutup. Karena Tes BR07 ditambahkan saat izin mati (B7a), ini membuktikan
  aplikasi menjadwalkan ulang setelah izin dinyalakan (BR-07, BR-11). Matriks AC: ✅ 23 · ◐ 0.
- Langganan Tes BR07 sudah dihapus dari iPhone.
- Keputusan penting dan alasannya: larangan memasang atau menjalankan build di iPhone asli
  dicabut, karena alasannya (menjaga jadwal B9 tetap utuh) sudah selesai.
- Catatan untuk sesi berikutnya: uji iPhone berikutnya B.2.H (`manual_test_auth.md` bagian 4,
  `./scripts/run_device.sh --release`), lalu B.3.H. Perubahan signing 7.4(a) tetap tidak
  di-commit.

### 2026-12-09 — Tugas B.3.0: dokumen keputusan B.3 (sinkronisasi)
- Yang dibuat/diubah (dokumen saja, tanpa kode): `architecture.md` (7.4 ditulis ulang menjadi
  7.4.1–7.4.8, keputusan baru di bagian 8, diagram bagian 1, catatan S9 di bagian 5),
  `roadmap.md` (rincian B.3.0–B.3.7, B.3.H, urutan pangkas, "Jangan dipangkas"),
  `requirements.md` (kriteria SY-1 … SY-16 di bagian 3, baris Tahap 2 di bagian 2), entri ini.
  `lib/`, `test/`, `android/`, `ios/`, `pubspec.yaml`, dan repo `substrack-api` tidak berubah.
- Keputusan (disetujui 9 Des 2026; rencana lengkap di luar repo:
  `~/Documents/project/_review/b3_rencana.md`, revisi 9 Des):
  - S1: hanya tabel `subscriptions` yang disinkronkan (termasuk kolom trial dan
    `reminderDaysBefore`). Kategori dan katalog tetap seed lokal; pengaturan dan jadwal
    notifikasi tetap lokal.
  - S2: HP lebih dulu dengan antrean kirim (`syncState`), menggantikan rancangan lama
    "menulis ke server dulu". Simpan tetap instan dan offline tidak berbeda dari online.
  - S3: sinkronisasi otomatis setelah masuk, saat dibuka (setelah rutinitas harian), saat
    kembali dari latar belakang (paling sering sekali per menit), ±2 detik setelah setiap
    perubahan; ditambah tombol "Sinkronkan sekarang" di bagian Akun. Tidak ada sinkronisasi
    saat aplikasi tertutup.
  - S4: 409 → isi sama: ambil `version` server saja; isi beda: versi server menang, perubahan
    lokal dibuang dengan pemberitahuan singkat.
  - S5: PUT dijawab 404 (dihapus di perangkat lain) → hapus menang, dengan pemberitahuan.
  - S6: data lokal tanpa akun otomatis diunggah ke akun yang pertama masuk dan digabung,
    dengan pemberitahuan satu kali "N langganan di HP ini disimpan ke akunmu".
  - S7: keluar = coba kirim, lalu hapus data langganan dan pengingat dari HP; dialog
    peringatan dulu bila masih ada perubahan belum terkirim. Sesi berakhir (401) **tidak**
    menghapus data. **Menggantikan K3** (entri B.2.0). Alasan: K3 diambil karena sebelum B.3
    data hanya ada di HP, jadi menghapusnya = kehilangan data. Setelah B.3 data tersimpan di
    server dan masuk lagi menariknya kembali; yang tersisa hanya kerugian K3 (akun lain di HP
    yang sama melihat dan mengunggah data itu, pengingat tetap berbunyi setelah keluar).
    Test K3 lama diubah di B.3.6, bukan sekarang; `session_expiry_test` K3 (401) tetap.
    Penjaga ganti akun setelah 401 (`lastUserId`) masuk "Jangan dipangkas".
  - S8: pengingat saat belum masuk hilang karena data dihapus saat keluar (S7), dengan
    `cancelAll` eksplisit. Isi notifikasi tidak diubah. Setelah 401 pengingat tetap berbunyi.
  - S9: `json_serializable` tidak dipakai; `fromJson`/`toJson` manual untuk satu DTO. Menutup
    K1 bagian JSON.
  - S10: tidak ada package baru (`clientRef` dari `Random.secure()`, test migrasi dengan
    `drift_dev` yang sudah terpasang).
  - Server sumber kebenaran setelah B.3: mengosongkan database server menghapus data HP yang
    sudah tersinkron pada pull berikutnya, dan itu disengaja (architecture.md 7.4.7, SY-16).
- Hasil pemeriksaan R4 (aturan aplikasi vs `substrack-api`; acuan server: `V1__init.sql`,
  `SubscriptionCreateRequest.java`, `SubscriptionUpdateRequest.java`,
  `SubscriptionRules.java`, `SubscriptionService.java`). Kesimpulan: tidak ada data yang
  dibuat lewat form atau rutinitas harian yang akan ditolak server, tetapi beberapa aturan
  server hanya dijaga kode Dart, bukan CHECK Drift. Temuan (bahan B.3.1/B.3.2):
  1. YEARLY ↔ `billingMonth`: server menolak kedua arah (`V1__init.sql:103-104`,
     `SubscriptionRules.java:62-67`, termasuk "Bulan tagihan hanya untuk siklus tahunan").
     Drift hanya memeriksa 1–12 (`tables.dart:87-89`, komentar "dijaga di domain"); aplikasi
     menjaganya lewat `BillingDateCalculator.anchorOf` (`billing_date_calculator.dart:13-20`).
     Cocok untuk data dari form; baris lama yang menyimpang akan menjadi `failed`.
  2. WEEKLY + pengingat 7: server `V1__init.sql:109-110`, `SubscriptionRules.java:73-74`
     (berlaku untuk semua status, juga TRIAL). Drift hanya `IN (1, 3, 7)`
     (`tables.dart:112-115`); aplikasi lewat `ReminderPlanner.isValidReminderDays`/
     `adjustReminderDays` (`reminder_planner.dart:68-86`) di form. Cocok.
  3. TRIAL wajib tiga kolom trial dan `priceIdr = priceAfterTrialIdr`: server
     `V1__init.sql:115-121`, `SubscriptionRules.java:79-91`. Drift tidak punya CHECK-nya
     (`tables.dart:118-122`); aplikasi lewat `_trialSubscription`
     (`subscription_form_view_model.dart:574-628`). Cocok. Status selain TRIAL boleh membawa
     kolom trial di kedua sisi.
  4. Rentang trial: server `V1__init.sql:122`, `SubscriptionRules.java:95-98`; aplikasi
     `TrialResolver.isValidTrialPeriod` (`trial_resolver.dart:13-17`). Sama: tanggal sama
     diterima.
  5. **`reminderDaysBefore` bawaan berbeda:** Drift `withDefault(3)` (`tables.dart:114`),
     server tanpa bawaan dan null = mati (`V1__init.sql:72-74`). DTO B.3.2 wajib selalu
     mengirim kunci ini, termasuk `null`.
  6. **Huruf enum berbeda:** Drift menyimpan `.name` huruf kecil (`tables.dart:16`,
     `billing_period.dart:2`, `subscription_status.dart:2-7`); server dan CHECK huruf besar
     dengan collation biner (`V1__init.sql:3-7, 98-99, 105-106`). DTO B.3.2 yang memetakan.
  7. Nama: server men-trim dengan `String.trim()` Java (`SubscriptionCreateRequest.java:102-106`,
     `SubscriptionUpdateRequest.java:99-103`), aplikasi dengan `trim()` Dart
     (`subscription_form_view_model.dart:22, 555, 653`). Keduanya beda untuk karakter kontrol
     ≤ U+0020 (hanya Java yang membuang) dan spasi Unicode seperti U+00A0 (hanya Dart). Karena
     aplikasi men-trim lebih dulu, yang tersisa hanya karakter kontrol: server menyimpan nama
     berbeda dari HP, lalu perbandingan "isi sama" (S4) melihatnya beda. Kemungkinan sangat
     kecil; B.3.3 menyimpan isi jawaban server setelah POST/PUT berhasil, bukan isi lokal.
     Panjang maks 100 sama-sama dihitung dalam unit UTF-16 (`String.length` Dart,
     `@Size` Java; `SubscriptionCreateRequest.java:46-47`).
  8. Tanggal tagihan: server sengaja tidak memeriksa rentang BR-13
     (`SubscriptionCreateRequest.java:69`), jadi baris offline yang belum di-roll-forward tetap
     diterima. Aplikasi lebih ketat; tidak masalah.
  9. **ID kategori dan katalog:** server memeriksa keberadaan (`SubscriptionService.java:157-164`)
     dengan ID eksplisit di `V2__seed.sql`. Seed aplikasi tidak memakai ID eksplisit
     (`seed_data.dart:5-10, 16-…`), jadi ID mengikuti urutan insert. Urutan nama sudah
     dibandingkan dan sama persis (6 kategori, 25 layanan), tetapi tidak ada test yang
     mengunci ID-nya. B.3.1 menambah test itu.
  10. `clientRef`: pola server `^[A-Za-z0-9_-]{1,64}$` (`SubscriptionCreateRequest.java:43`);
      rencana 22 karakter base64url tanpa padding cocok.
  11. Sama di kedua sisi: harga dan harga setelah trial 1–100.000.000, `billingDay` 1–31,
      `billingMonth` 1–12, `status` dan `billingPeriod` lima/empat nilai, `statusChangedAt`
      wajib, `isConverted` (null dibaca false di server).
- Catatan untuk sesi berikutnya:
  - B.3.1: snapshot skema v1 dibuat dari commit **sebelum** tabel diubah; test ID seed (R4
    no. 9).
  - B.3.2: DTO mengirim semua kunci termasuk null, enum huruf besar (R4 no. 5, 6).
  - Aturan iPhone tetap: tidak ada build di iPhone asli sampai 7.4 ditutup; B.3.H setelahnya.

### 2026-12-09 — Tugas B.2.9: uji menyeluruh US-01 dan penutupan B.2
- Yang dibuat/diubah:
  - Test: `register_screen_test` › "daftar berhasil → Dashboard, sesi tercatat" ditambah
    pemeriksaan petunjuk 7.5b (G1); `app_router_test` › "alur US-01 utuh: …" baru (G2,
    `// US-01 AC1–AC3`). 1062 total: 1061 lama lulus, tidak ada yang dilemahkan; 1 baru.
  - Dokumen: `docs/manual_test_auth.md` (baru, MTA-01 – MTA-14, bagian iPhone), bagian 4
    US-01 di `acceptance_test_mvp.md`, README (backend dan alur akun; bagian Reflection tidak
    disentuh), rujukan di architecture.md 7.3, roadmap (B.2.9 diperjelas, B.2.H baru),
    catatan uji B.2.7 di entri B.2.7.
  - `lib/`, `android/`, `ios/`, `pubspec.yaml` tidak berubah.
- Keputusan penting dan alasannya (disetujui 9 Des 2026):
  - B.2 dicentang setelah putaran MTA di emulator Android dan iOS Simulator lulus. Uji iPhone
    lewat hotspot menjadi butir terpisah B.2.H, segera setelah 7.4 ditutup.
  - AC US-01 dipecah menjadi tiga (password minimal 8, email ganda, password salah), plus
    pelengkap P1–P3 (sesi, 401, server mati) di luar hitungan 23 AC MVP.
- Hasil uji manual MTA (oleh pemilik, 9 Des 2026): lulus semua. Emulator Android
  (`uji.b29.android@substrack.test`) MTA-01 – MTA-13 ✅; iOS Simulator (iPhone 16, iOS 18.6,
  `uji.b29.ios@substrack.test`) MTA-01 – MTA-14 ✅. US-01: ✅ 3/3 AC. B.2 dicentang.
- Ditunda (dikumpulkan di sini):
  - B.3: pengingat tetap berbunyi saat belum masuk dan isinya memuat nama langganan; data
    lokal dipakai bersama semua akun di HP yang sama dan keputusan menghapusnya saat keluar
    (K3); migrasi data lokal ke akun; request sinkronisasi memakai interceptor dan aturan 401
    yang sama; `json_serializable` (K1).
  - US-17 (P.1): posisi bagian Akun masih sementara; ubah nama, email, password.
  - B.2.H: uji iPhone lewat hotspot. 7.4(e): izin HTTP HP Android asli (K5), hanya bila
    dipakai. Izin INTERNET di manifest release: saat ada server HTTPS.
  - Batas yang diterima: belum pernah masuk + server mati = tidak bisa masuk (K2); token 7
    hari tanpa refresh.

### 2026-12-09 — Tugas B.2.8: AuthInterceptor dan penanganan 401
- Yang dibuat/diubah:
  - Baru: `lib/data/api/auth_interceptor.dart` (`AuthInterceptor`),
    `lib/data/api/session_rejection_signal.dart` (`SessionRejectionSignal`),
    `lib/data/services/cached_token_storage.dart` (`CachedTokenStorage`).
  - Diubah: `lib/data/providers.dart` (interceptor di `apiClientProvider`,
    `sessionRejectionSignalProvider`, `tokenStorageProvider` dibungkus cache),
    `auth_session_view_model.dart` (`GET /auth/me` di latar belakang setelah sesi dipulihkan,
    menerima token ditolak, `SessionNotice`/`sessionNoticeProvider`), `login_screen.dart`
    (pemberitahuan sesi berakhir), `remote_auth_repository.dart` (komentar saja),
    `test/fakes/fake_auth_repository.dart` (`fetchProfile` palsu, `logoutGate`); `*.g.dart`.
  - Test: 1061 total. 1018 test lama: 1017 lulus tanpa diubah; **1 diubah** (disetujui):
    `settings_screen_test` "cek server: tanpa request sebelum diketuk" sekarang hanya
    memeriksa tidak ada request `/actuator/health`, karena `/auth/me` saat start memang
    berjalan. 43 baru: interceptor 16, cache 8, sesi berakhir 19 (termasuk layar dan K3).
    Teks `SessionExpired.message` tidak diubah.
- Keputusan penting dan alasannya (disetujui 9 Des 2026):
  - P1: `/auth/me` saat start sesuai roadmap; P2: satu kalimat, `SessionExpired().message`.
  - Token dibaca dari cache memori, bukan Keychain per request. Sesi tidak terbaca → request
    tidak dikirim (bukan dikirim tanpa token).
  - Interceptor → sinyal → `AuthSessionNotifier`, supaya lapisan data tidak mengenal UI.
    Token yang ditolak dibandingkan dengan token sesi saat ini: penolakan token lama
    diabaikan, dan beberapa 401 bersamaan hanya menghapus sekali.
  - 401 tetap mengeluarkan pengguna walau sesi gagal dihapus (alasan di architecture.md 7.3).
- Catatan untuk sesi berikutnya:
  - Uji manual lulus di emulator Android dan iOS Simulator (oleh pemilik project): secret
    sementara → keluar saat dibuka dengan pemberitahuan; password salah → pesan login,
    pemberitahuan hilang; server normal → masuk lagi, data langganan tetap ada; offline →
    Dashboard tanpa pemberitahuan, CRUD lokal berjalan. iPhone asli belum (sampai 7.4).
  - Cara aman membuat token tidak berlaku tanpa membuka `.env`: jalankan server dengan
    `SUBSTRACK_JWT_SECRET="$(openssl rand -base64 48)"` (environment menang atas `.env`).
  - B.3: request sinkronisasi otomatis mendapat token dan aturan 401 yang sama.

### 2026-12-09 — Tugas B.2.7: login wajib dan bagian Akun di Pengaturan
- Yang dibuat/diubah:
  - Baru: `lib/routing/auth_redirect.dart` (`authRedirect`, aturan redirect Dart murni),
    `lib/ui/settings/widgets/account_section.dart` (email + "Keluar" + dialog konfirmasi),
    `test/routing/auth_redirect_test.dart`, `test/routing/app_router_test.dart`.
  - Diubah: `app_router.dart` (rute `/loading`, `redirect`, `refreshListenable` lewat
    `ValueNotifier` yang disentuh `ref.listen` sesi; `AppRoutes.loading`),
    `auth_session_view_model.dart` (`signOut()`), `login_screen.dart` dan `register_screen.dart`
    (`context.go('/')` sementara dihapus), `settings_screen.dart` (bagian Akun di bawah
    Pengingat), `test/helpers/test_providers.dart` (bawaan **sudah masuk**: `testSession`),
    `test/fakes/fake_auth_repository.dart` (`logoutError`, `logoutCount`).
  - Dihapus: `lib/ui/settings/widgets/login_debug_tile.dart` (baris debug "Layar Masuk
    (sementara)"). Alat debug yang tersisa: notifikasi uji, notifikasi terjadwal, cek server.
  - Test: 1018 total. Dari 992 test lama: 986 lulus tanpa diubah; **5 diubah atau diganti**
    karena perilaku yang diujinya sengaja berubah:
    1. `test_providers_test` "bawaan: FakeTokenStorage kosong" → "berisi testSession".
    2. `providers_test.dart` (B.2.4) "bawaan helper: belum masuk …" → "sudah masuk sebagai
       testSession dan server dianggap mati, …"; pemeriksaan login dan jumlah request tetap.
       Tidak ada di rencana awal; dilaporkan lalu disetujui.
    3. `login_screen_test` "dari alat debug Pengaturan: masuk berhasil → Dashboard" → "belum
       masuk → layar Masuk; masuk berhasil → Dashboard" (lewat redirect).
    4–5. `settings_screen_test` grup "layar Masuk sementara (B.2.5)" (3 test, fiturnya
       dihapus) → grup "bagian Akun (B.2.7)".
    `auth_session_view_model_test` "bawaan helper → null" ternyata tidak perlu diubah (sudah
    memberi `FakeTokenStorage()` eksplisit). 29 test baru: redirect 11, router 8, `signOut` 3,
    bagian Akun 7 (dialog diuji di Android dan iOS).
- Keputusan penting dan alasannya:
  - Selama sesi dibaca → `/loading?from=…`, tidak pernah `/login`; layar Masuk tidak sempat
    berkedip bagi yang sudah masuk. `from` menjaga alamat tujuan (test lama memanggil
    `router.go` sebelum sesi selesai dibaca); hanya alamat di dalam aplikasi yang diikuti.
  - Keluar gagal → tetap masuk + SnackBar; state tidak dijadikan loading selama keluar.
  - Bagian Akun di bawah Pengingat **sementara**; tata letak final di US-17. Tanpa tempat kosong
    untuk Profil/Premium.
  - Keadaan belum masuk di test lewat parameter `tokenStorage` yang sudah ada, bukan
    parameter `session:` baru (b2_rencana).
- Catatan untuk sesi berikutnya:
  - Uji manual pemilik, 9 Des 2026: lulus di emulator Android dan iOS Simulator. Sudah masuk →
    langsung Dashboard tanpa layar Masuk berkedip; sesi bertahan saat server mati; bagian Akun
    tampil; Keluar → Batal dan Keluar (dialog adaptif di iOS); setelah keluar tidak bisa
    kembali ke Dashboard; buka ulang setelah keluar → layar Masuk; masuk lagi lewat redirect;
    data langganan tetap ada. iPhone asli tidak dipakai sampai 7.4 ditutup.
  - Pengingat tetap berbunyi saat belum masuk, dan isinya memuat nama langganan: tinjau di B.3.
  - B.2.8: `GET /auth/me` dan banner sesi berakhir memakai `signOut`/state sesi yang sama.

### 2026-12-09 — Tugas B.2.6: layar Daftar
- Yang dibuat/diubah:
  - Baru: `lib/ui/auth/view_models/register_view_model.dart` (`RegisterViewModel`,
    `RegisterState`, `RegisterField`, enum `RegisterResult`), `lib/ui/auth/widgets/register_screen.dart`,
    `auth_prefill.dart` (`AuthPrefill`: email dan pemberitahuan antar layar lewat `extra`);
    `*.g.dart` hasil build_runner (hash `auth_session_view_model.g.dart` ikut diperbarui).
  - Diubah: `lib/utils/auth_validators.dart` (`validateRegisterEmail`,
    `validateRegisterPassword`), `login_screen.dart` (parameter `prefill`, pemberitahuan,
    tautan "Belum punya akun? Daftar"), `app_router.dart` (rute `/register`, `extra` →
    `AuthPrefill`), `test/fakes/fake_auth_repository.dart` (`register` berhasil secara
    bawaan; `registerError`, `registerGate`, `registerCalls`).
  - Test: 50 baru (991 total); 941 test lama lulus tanpa diubah.
- Keputusan penting dan alasannya:
  - D1: daftar → login otomatis → Dashboard. Login otomatis gagal (apa pun sebabnya) →
    layar Masuk dengan email terisi, password kosong, pemberitahuan "Akun berhasil dibuat.
    Silakan masuk."; daftar tidak diulang karena akan dijawab `EmailTaken`.
  - D3: tautan Masuk ⇄ Daftar memakai `pushReplacement` dan membawa email yang sudah diketik,
    jadi layar auth tidak menumpuk dan tombol kembali tetap ke Pengaturan sebelum B.2.7.
    Tautan ini juga jalan keluar bila register kena timeout padahal akun sudah dibuat.
  - Validasi daftar: aplikasi **tidak boleh lebih ketat dari server**. Email: wajib (definisi
    kosong `isBlank` Java), maks 254 karakter setelah trim, dan ada `@`; selebihnya server
    (`errors.email` di bawah kolom), termasuk spasi (`"a b"@c.com` sah di server). Password: sama persis dengan server (NotBlank Java, 8–64 unit UTF-16, 72 byte
    UTF-8 versi Java, urutan dan teks pesan sama). Perilaku Java (`isBlank`, `trim`,
    `getBytes(UTF_8)`) dicek dengan jshell terhadap Hibernate Validator 9.1.6.
- Catatan untuk sesi berikutnya: B.2.7 menghapus `context.go('/')` di `LoginScreen._submit`
  dan `RegisterScreen._submit` (redirect yang memindahkan pengguna). Login validator
  (`validateEmail`) tetap longgar seperti B.2.5. Uji manual B.2.6 (langkah 1–8) lulus di
  emulator Android, setelah aturan "tanpa spasi" pada email dihapus; iOS Simulator dicakup
  `docs/manual_test_auth.md` MTA-02, 03, 04, 08 (lulus 9 Des 2026, entri B.2.9).

### 2026-12-09 — Tugas B.2.5: layar Masuk, AuthSessionNotifier, cadangan Android
- Yang dibuat/diubah:
  - Baru: `lib/ui/auth/view_models/auth_session_view_model.dart` (`AuthSessionNotifier`,
    provider `authSessionProvider`), `login_view_model.dart` (`LoginViewModel`, `LoginState`,
    `LoginField`), `lib/ui/auth/widgets/login_screen.dart`, `auth_form_fields.dart`
    (`EmailField`, `PasswordField` dengan tombol mata), `lib/utils/auth_validators.dart`,
    `lib/ui/settings/widgets/login_debug_tile.dart`; `*.g.dart` hasil build_runner.
  - Diubah: `lib/routing/app_router.dart` (rute `/login` di luar shell),
    `settings_screen.dart` (baris debug "Layar Masuk (sementara)").
  - Android (hanya tiga file): `res/xml/data_extraction_rules.xml`, `res/xml/backup_rules.xml`
    (baru), `AndroidManifest.xml` main (`dataExtractionRules` + `fullBackupContent`).
  - Test: `FakeAuthRepository`; parameter `authRepository` di `createTestContainer` dan
    `testProviderScope` (bawaan tidak di-override). Baru: `auth_validators_test` (8),
    `auth_session_view_model_test` (5), `login_view_model_test` (16), `login_screen_test`
    (12). Tambahan di file lama: `test_providers_test` (+2), `settings_screen_test` (+3),
    `remote_auth_repository_test` (+1: gagal membaca sesi di `fetchProfile` tidak mencatat
    token dan tidak menulis sesi).
  - Dokumen: AGENTS.md (ViewModel boleh `Notifier` biasa), architecture.md bagian 1 dan 7.3,
    roadmap (B.2.5 dicentang).
- Keputusan penting dan alasannya (disetujui 9 Des 2026):
  - `LoginViewModel` = `Notifier<LoginState>`, bukan `AsyncNotifier`: layar tidak memuat data
    saat dibuka (preseden `ServerCheckViewModel`).
  - Pintu masuk sementara: rute `/login` permanen + baris debug di Pengaturan (`kDebugMode`).
    Berhasil masuk → `context.go('/')`, dihapus di B.2.7.
  - Email login berformat longgar (ada `@`, tanpa spasi, setelah trim). Password tidak pernah
    di-trim (diuji di ViewModel, layar, validator, dan repository).
  - Server memangkas dan mengecilkan huruf email saat login: `substrack-api`
    `src/main/java/com/hafizadra/substrack/api/auth/LoginRequest.java:23-27`
    (`email.trim().toLowerCase(Locale.ROOT)`), sama dengan `RegisterRequest.java:36-40`.
    Aplikasi tetap trim di `RemoteAuthRepository._credentials` (B.2.4).
  - Bug ditemukan lewat test: `restoreSession` yang selesai setelah login menimpa sesi baru
    dengan hasil lama (Riverpod tetap memakai hasil `build`). Diperbaiki di
    `AuthSessionNotifier.build`.
  - Nama file `shared_prefs` plugin (flutter_secure_storage 11.2.0) dipastikan di emulator
    lewat `adb shell run-as … ls shared_prefs`: `FlutterSecureStorage.xml`,
    `FlutterSecureKeyStorage.xml`, `FlutterSecureStorageConfiguration:FlutterSecureStorage.xml`.
    File dibuat saat sesi pertama kali dibaca, bukan baru saat login. `FlutterSecureStorageConfiguration.xml`
    (nama lama yang hanya dibaca plugin) tidak muncul, jadi tidak dimasukkan. Uji `bmgr` tidak
    dilakukan (sesuai keputusan); atribut dan isi XML terbukti masuk APK lewat `aapt2 dump`.
- Hasil: `flutter analyze` bersih; `flutter test` 941 lulus (894 lama tanpa diubah + 47 baru);
  `git diff ios/` kosong; `android/` hanya tiga file di atas.
- Uji di emulator Android (oleh agent, server lokal + akun uji `uji.b25@substrack.test` dibuat
  lewat `curl`): password salah → "Email atau password salah", password dikosongkan, email
  tetap; benar → Dashboard; aplikasi ditutup dan dibuka lagi → "Masuk sebagai
  uji.b25@substrack.test"; server dimatikan → "Server tidak dapat dihubungi…", tanpa crash,
  isian tetap.
- Uji manual pemilik, 9 Des 2026: lulus semua di emulator Android dan iOS Simulator (iPhone 16,
  iOS 18.6): validasi kolom kosong dan format email, tombol mata, password salah, masuk
  berhasil dengan Enter, sesi tetap ada setelah aplikasi ditutup dan dibuka lagi, pesan saat
  server mati. **Uji B.2.1 yang tertunda di iOS selesai:** "Cek server" di iOS Simulator
  lulus.
- Catatan untuk sesi berikutnya: B.2.6 memakai `EmailField`/`PasswordField`
  (`autofillHints: [AutofillHints.newPassword]`) dan menambah validator 8–64 karakter;
  `FakeAuthRepository.register` masih `UnimplementedError`. B.2.7 menghapus
  `context.go('/')` di `LoginScreen._submit` dan baris debug bila sudah ada bagian Akun.

### 2026-12-09 — Tugas B.2.4: AuthRepository + RemoteAuthRepository
- Yang dibuat/diubah:
  - Baru: `lib/data/repositories/auth_repository.dart` (interface: register, login,
    restoreSession, fetchProfile, logout), `lib/data/repositories/remote_auth_repository.dart`,
    `test/data/repositories/remote_auth_repository_test.dart` (38 test).
  - Diubah: `lib/data/providers.dart` (+ `providers.g.dart`) `authRepositoryProvider`;
    `test/fakes/fake_token_storage.dart` ditambah `readError`/`writeError`/`clearError`
    (bawaan `null`); `test/data/providers_test.dart` +2 test provider.
  - Dokumen: architecture.md 7.3 (butir AuthRepository), roadmap (B.2.4 dicentang, catatan di
    B.2.5 dan B.2.8).
- Keputusan penting dan alasannya:
  - Kontrak server diperiksa di `substrack-api`: register 201 `UserResponse` tanpa token; login
    200 `{accessToken, tokenType, expiresIn, user}`; `GET /auth/me` ada; tidak ada endpoint
    logout; email di-trim + `toLowerCase(Locale.ROOT)` di constructor `RegisterRequest` dan
    `LoginRequest`.
  - Semua `DioException` lewat `authFailureFrom` tanpa aturan per endpoint. Diperiksa sebelum
    menulis test: `authFailureFrom` memetakan 400 `VALIDATION` → `ValidationFailed`
    (`auth_failure_mapping.dart:17-18`), sehingga register dan login sama-sama mengharapkan
    `ValidationFailed`; 500 → `ServerFailure`. Test pembeda `code`: login 401
    `INVALID_CREDENTIALS` → `InvalidCredentials` (bukan `SessionExpired`), fetchProfile 401
    `UNAUTHORIZED` → `SessionExpired` (bukan `InvalidCredentials`).
  - `fetchProfile` menerima sesi eksplisit dan memasang header lewat `Options`; guard token
    sebelum menulis email baru. `FakeAuthRepository` ditunda ke B.2.5 (belum ada pemakai).
  - Logger bisa diganti agar "dicatat tanpa token" bisa diuji; bawaan `dart:developer log`.
  - `test_providers.dart` tidak diubah: bawaan helper (`OfflineHttpAdapter` + `FakeTokenStorage`
    kosong) sudah membuat `RemoteAuthRepository` aman di test.
- Hasil: `flutter analyze` bersih; `flutter test` 894 lulus (854 lama tanpa diubah + 40 baru);
  `git diff ios/ android/` kosong.
- Catatan untuk sesi berikutnya: B.2.5 membuat `FakeAuthRepository` + parameter
  `authRepository` di helper. B.2.8: interceptor jangan menimpa `Authorization` yang sudah ada.

### 2026-12-09 — Keputusan setelah B.2: US-17 Profil, prototipe Premium, admin tidak dikerjakan
- Yang diubah (dokumen saja, tanpa kode):
  - `docs/requirements.md`: tabel tahap rilis (baris "Setelah Tahap 2"; US-14/US-15 pindah ke
    Won't), US-17 Profil, prototipe UI Premium + model freemium, alasan admin tidak dikerjakan;
    pertanyaan terbuka 1 ditandai terjawab (fitur akun ditargetkan ada saat pengumpulan,
    backend lokal di MacBook, penilaian lewat presentasi).
  - `docs/roadmap.md`: urutan setelah MVP dengan tenggat awal Januari 2027; bagian baru
    "Setelah Tahap 2" (P.1 US-17, P.2 prototipe Premium, P.3 persiapan presentasi); R2.1
    menjadi "bila sempat"; R2.5 dicoret.
  - `docs/architecture.md`: urutan bagian Akun di Pengaturan (7.3); dua baris keputusan
    (bagian 8).
- Keputusan penting dan alasannya (dari pemilik project):
  - Urutan: B.2 → B.3 → US-17 + prototipe Premium → R2.1 bila sempat → persiapan presentasi.
    Minggu terakhir sebelum pengumpulan (awal Januari 2027) tidak dipakai untuk fitur baru.
  - US-17 (Should) setelah B.3. Nama tampilan opsional dan hanya lewat Profil; ganti email dan
    password wajib password saat ini; email terpakai → "Email sudah digunakan"; ganti password
    membuat token lama di perangkat lain tidak berlaku. Backend: Flyway V3 + endpoint + test.
  - Premium hanya prototipe UI untuk presentasi (freemium: Rp12.900/bulan atau Rp99.000/tahun).
    Tombol "Upgrade" hanya menampilkan dialog "Pembayaran tidak tersedia di versi demo"; tanpa
    label "Segera hadir"; tanpa backend. B.3 tetap berlaku untuk semua pengguna.
  - Bagian Akun: email → Profil → SubsTrack Premium → Keluar (B.2.7 baru email dan Keluar).
  - Admin katalog dan kategori (R2.5, US-14, US-15) tidak dikerjakan: katalog lewat migrasi
    Flyway; kolom `role` dan klaim role di JWT dipertahankan. US-16 tetap Rilis 3. Teks
    proposal/laporan disesuaikan sebelum presentasi (P.3).
- Catatan untuk sesi berikutnya:
  - Nomor migrasi: V3 dipakai US-17. Perubahan katalog sesudahnya memakai nomor berikutnya;
    bila katalog perlu diubah lebih dulu, nomor US-17 ikut bergeser.
  - Saat merinci US-17: pastikan cara token lama ditolak setelah ganti password (penanda waktu
    dibandingkan dengan waktu terbit token), dan apakah ganti email memengaruhi token yang
    sedang dipakai. Itu bergantung pada isi klaim JWT di `substrack-api`.
  - Model freemium menyebut sinkronisasi banyak perangkat, ekspor, dan analisis per kategori
    sebagai Premium, tetapi di aplikasi tidak ada pembatasan; cakupan US-09 dan US-11 tidak
    berubah. Ini dijelaskan saat presentasi.

### 2026-12-09 — Tugas B.2.3: flutter_secure_storage, TokenStorage, penanda instal ulang
- Yang dibuat/diubah:
  - `pubspec.yaml`/`pubspec.lock`: `flutter_secure_storage` 11.2.0 (+ `_darwin` 0.4.3,
    `_platform_interface` 2.1.1, `_linux` 3.0.3, `_web` 2.1.1, `_windows` 4.2.2,
    `ffi_leak_tracker` 0.1.2, `win32` 6.4.0); tidak ada versi paket lama yang berubah. minSdk
    plugin 24 = `flutter.minSdkVersion`; iOS plugin 13 < target app 15.0. `git diff ios/
    android/` kosong setelah `pub add` (Swift Package Manager menulis ke `ephemeral`).
  - `lib/domain/models/auth_session.dart`: `AuthSession` (dibuat lebih awal dari B.2.4);
    `toString` tidak mencetak token.
  - `lib/data/services/token_storage.dart` (interface) dan `secure_token_storage.dart`
    (item JSON `auth_session`, opsi Keychain/Keystore, penanda `auth_installed`).
  - `lib/data/providers.dart`: `tokenStorageProvider`, `apiHttpAdapterProvider` (`null` di
    aplikasi); `apiClientProvider` memakai adapter itu.
  - Test: `FakeTokenStorage`, `OfflineHttpAdapter`, helper `tokenStorage:`/`httpAdapter:` +
    `setTestSecureStorage()`. Test baru: `secure_token_storage_test.dart` (16),
    `auth_session_test.dart` (3), `test_providers_test.dart` (5). Total 854 (sebelumnya 830);
    test lama tidak diubah.
  - `docs/architecture.md` 7.3: pengaturan Keychain/Keystore, penanda, helper test.
- Keputusan penting dan alasannya (disetujui 9 Des 2026):
  - A: seluruh sesi disimpan sebagai satu item JSON, supaya email tersedia saat server mati.
  - B: bawaan `FakeTokenStorage` di helper **kosong**; bawaan "sudah masuk" baru di B.2.7
    sesuai roadmap. Ini berbeda dari catatan lama `~/Documents/project/_review/b2_rencana.md`
    (tabel tugas B.2.3: "helper test diberi bawaan token palsu"); sebelum B.2.7 belum ada yang
    membaca token, jadi bawaan kosong tidak mengubah perilaku test.
  - C: pengecualian cadangan Android ditunda ke B.2.5 (dicatat di roadmap), karena plugin v11
    memakai beberapa file `shared_prefs` dengan nama turunan yang perlu dipastikan di emulator.
  - Helper tidak meng-override `apiClientProvider` langsung: dua test lama sudah
    meng-override-nya, dan Riverpod menolak override ganda. Karena itu dibuat
    `apiHttpAdapterProvider`.
- Catatan untuk sesi berikutnya:
  - Belum ada layar yang memakai `TokenStorage`; pemeriksaan di Simulator/emulator mulai B.2.5.
  - B.2.4: `PlatformException` dari Keychain/Keystore diteruskan apa adanya oleh
    `SecureTokenStorage`; repository yang memutuskan penanganannya.

### 2026-12-09 — Tugas B.2.2: ApiError, AuthFailure, dan pemetaannya
- Yang dibuat/diubah:
  - `lib/data/api/api_error.dart`: `sealed class ApiError` + `ApiError.fromDioException`.
    Jaringan (`connectionError`, semua timeout, `unknown` + `SocketException`/`HttpException`)
    → `ApiUnreachable`; `badResponse` → `ApiProblem` (ProblemDetail dibaca toleran: kolom
    bertipe salah dianggap tidak ada); `unknown` + `FormatException` dan `transformTimeout` →
    `ApiInvalidResponse`; `cancel` → `ApiCancelled`; `badCertificate` dan `HandshakeException`
    → `ApiBadCertificate`.
  - `lib/domain/models/auth_failure.dart`: `sealed class AuthFailure` (7 varian, termasuk
    `ServerFailure` baru untuk 5xx) dengan getter `message`.
  - `lib/data/api/auth_failure_mapping.dart`: `authFailureFrom(ApiError)`, mencocokkan pasangan
    status + `code`.
  - `test/fakes/fake_http_adapter.dart`: `FakeHttpResponse.raw` untuk body HTML/JSON rusak;
    test lama tidak berubah.
  - Test baru: `test/data/api/api_error_test.dart`, `test/data/api/auth_failure_mapping_test.dart`,
    `test/domain/models/auth_failure_test.dart` (51 test). Total 830 (sebelumnya 779).
  - `docs/architecture.md`: daftar folder B.2 dan 7.3 (pemetaan error, sumber teks pesan).
- Keputusan penting dan alasannya (disetujui 9 Des 2026):
  - `ServerFailure` dipisah dari `UnexpectedFailure` karena teksnya berbeda.
  - Teks milik aplikasi untuk semua `code`; hanya pesan per kolom `errors` dari server
    (alasan di architecture.md 7.3).
  - `ApiCancelled` dan `ApiBadCertificate` → `UnexpectedFailure`.
  - Temuan di source dio 5.11.1: body ber-header JSON yang rusak membuat status hilang
    (`unknown` + `FormatException`), sedangkan body `text/html` tetap membawa status.
- Catatan untuk sesi berikutnya:
  - B.2.4: body 2xx yang bentuknya tidak sesuai kontrak (misalnya halaman login Wi-Fi publik
    yang menjawab 200 HTML) dilempar sebagai `ApiInvalidResponse`.
  - B.2.6: `receiveTimeout` saat register bisa terjadi padahal akun sudah dibuat di server;
    mendaftar ulang lalu dijawab `EmailTaken`. Pertimbangkan pesan atau login otomatis untuk
    kasus ini.
  - `authFailureFrom` tidak tahu endpoint mana yang dipanggil. Bila login dijawab 401
    `UNAUTHORIZED` (seharusnya tidak terjadi karena server mengabaikan token di login),
    hasilnya `SessionExpired`; B.2.4/B.2.8 perlu memastikan ini tidak mengeluarkan pengguna
    secara keliru.

### 2026-12-09 — Tugas B.2.1: dio, alamat server, izin HTTP lokal, cek server
- Yang dibuat/diubah:
  - `pubspec.yaml`/`pubspec.lock`: `dio` 5.11.1 (+ `dio_web_adapter` 2.2.2 sebagai
    dependensinya); paket lain tidak berubah versi.
  - `lib/config/api_config.dart`: `apiBaseUrl(platform)` = `--dart-define API_BASE_URL` bila
    ada, selain itu `http://10.0.2.2:8080` (Android) / `http://localhost:8080` (lainnya);
    spasi dan `/` di akhir dibuang.
  - `lib/data/api/api_client.dart`: `ApiClient` (Dio, `baseUrl + /api/v1`, timeout koneksi
    5 dtk, terima 10 dtk; `serverUrl()` untuk path di luar `/api/v1`).
  - `lib/data/services/server_health_service.dart`: `GET /actuator/health` → `connected`,
    `unreachable` (connectionError dan semua timeout jaringan), `unhealthy` (ada jawaban tetapi
    bukan `UP`, termasuk `transformTimeout` yang baru ada di dio 5.11).
  - `lib/data/providers.dart`: `apiBaseUrlProvider`, `apiClientProvider`,
    `serverHealthServiceProvider` (keepAlive). `api_config` di-import dengan prefix karena
    nama fungsinya sama dengan fungsi provider.
  - Pengaturan (alat debug): `ServerCheckViewModel` + `ServerCheckTile` "Server: … [Cek
    server]".
  - `ios/Runner/Info.plist`: `NSAllowsLocalNetworking` + `NSLocalNetworkUsageDescription`.
    Android: `src/debug/res/xml/network_security_config.xml` + `networkSecurityConfig` di
    manifest debug (terbukti masuk ke APK debug lewat `aapt2 dump`).
  - `scripts/run_device.sh` (belum pernah dijalankan; hanya untuk iPhone asli oleh pemilik).
  - Test: `api_config_test`, `server_health_service_test` (adapter palsu + socket lokal
    sungguhan: tipe konten actuator `+json` dan port tertutup), `server_check_view_model_test`,
    tambahan grup "cek server" di `settings_screen_test`, `test/fakes/fake_http_adapter.dart`.
    Total 779 test lulus.
- Hasil percobaan izin HTTP (dio memakai `HttpClient` dari `dart:io`), 9 Des 2026:
  - Emulator Android (build debug, config terpasang): server mini di dalam aplikasi lewat
    `127.0.0.1` (ada di daftar) dan lewat `10.0.2.15` (tidak ada) sama-sama tersambung; IP Mac
    `10.13.254.11:8080` (tidak ada di daftar) tersambung; `http://example.com` dijawab (404
    dari situsnya). Jadi `network_security_config` **tidak membatasi dio**.
  - iOS Simulator: `localhost`, IP Mac, dan `http://example.com` (domain internet, yang untuk
    NSURLSession tetap diblokir ATS walau `NSAllowsLocalNetworking` aktif) semuanya
    tersambung lewat HTTP. Jadi ATS **tidak berlaku untuk dio**.
  - Kesimpulan: kedua pengaturan tetap dipasang (keputusan pemilik) sebagai pagar untuk kode
    platform (WebView, plugin native), bukan pembatas lalu lintas Dart. Pembatas sebenarnya
    untuk aplikasi: alamat hanya dari `api_config.dart`. `NSLocalNetworkUsageDescription`
    tetap dibutuhkan di iPhone asli (izin Jaringan Lokal berlaku untuk semua socket); ini
    belum diuji karena 7.4 belum ditutup.
  - Cek server di UI: emulator Android diuji lewat ketukan `adb` (server menyala → "Server
    terhubung"; server mati → "Server tidak dapat dihubungi", tanpa crash). iOS Simulator
    diuji lewat probe sementara memakai `ServerHealthService` yang sama (menyala →
    `connected`; mati → `connectionError` "Connection refused" → `unreachable`). Probe sudah
    dihapus.
  - Uji manual pemilik, 9 Des 2026: emulator Android lulus ("Server: http://10.0.2.2:8080";
    Cek server → "Server terhubung"; server dimatikan → "Server tidak dapat dihubungi", tanpa
    crash). **Ketukan "Cek server" di iOS Simulator tertunda**: aplikasi Simulator tidak
    terpasang setelah update Xcode 27 (komponen iOS 27.2, 16,64 GB, sedang diunduh). Ketukan
    itu diverifikasi setelah komponen terpasang; logikanya sudah teruji lewat probe di atas.
    **Selesai 9 Des 2026 (dicatat di B.2.5):** "Cek server" di iOS Simulator (iPhone 16,
    iOS 18.6) lulus.
- Catatan untuk sesi berikutnya:
  - `docs/architecture.md` 7.3 sudah dikoreksi sesuai hasil percobaan (pengaturan tetap
    terpasang sebagai pagar kode platform; alamat koneksi dari `api_config.dart`).
  - Usulan untuk B.2.3: `test/helpers/test_providers.dart` memberi bawaan
    `apiClientProvider` palsu (`ApiClient` dengan `FakeHttpAdapter`), bersama
    `FakeTokenStorage`, supaya tidak ada test yang tanpa sengaja membuat koneksi sungguhan.
    Saat ini test yang memakai jaringan meng-override provider itu sendiri.
  - Saat menguji: bila `/actuator/health` lambat (MySQL mati), hasilnya `receiveTimeout` →
    "tidak dapat dihubungi" setelah 10 dtk, padahal server Spring hidup.

### 2026-12-09 — Tugas B.2.0: dokumen B.2 (sekaligus menutup B.1.0)
- Yang dibuat/diubah (dokumen saja, tanpa kode):
  - `docs/roadmap.md`: nama repo `substrack-api`; B.1 dicentang dengan rincian B.1.0–B.1.9;
    rincian B.2.0–B.2.9.
  - `docs/architecture.md`: folder tambahan B.2 (bagian 2), rute `/loading`, `/login`,
    `/register` dan aturan redirect (bagian 3), package `dio` dan `flutter_secure_storage`
    (bagian 5), bagian 7 ditulis ulang (backend, kontrak API, rancangan aplikasi B.2, B.3),
    keputusan K2–K4 (bagian 8).
  - `docs/manual_test_reminders.md` 1.6: saran build release untuk demo di iPhone.
- Ringkasan Tahap 2 B.1 (repo `substrack-api`, publik, di luar repo ini): B.1.1–B.1.9 selesai
  8–9 Des 2026, 330 test lulus. Java 21, Spring Boot 4.2.0, MySQL 9.5 + Flyway, JWT HS256 7
  hari tanpa refresh token, ProblemDetail + `code` + `errors`, isolasi pemilik (404),
  `clientRef` idempoten, `version` (409), Swagger UI, `scripts/demo.sh`, akses dari Safari
  iPhone lewat hotspot sudah teruji. B.1.1 dikerjakan sebelum B.1.0 atas permintaan; B.1.0
  (dokumen di repo aplikasi) baru ditulis sekarang bersama B.2.0. Perbedaan skema dengan AFL 1
  dicatat di README `substrack-api` dan diringkas di architecture.md 7.1.
- Keputusan B.2 (disetujui 9 Des 2026, rencana lengkap di luar repo:
  `~/Documents/project/_review/b2_rencana.md`):
  - K1: package `dio` dan `flutter_secure_storage`. `json_annotation`/`json_serializable`
    ditunda ke B.3; B.2 cukup `fromJson` manual untuk tiga bentuk JSON kecil.
  - K2: login wajib. Konsekuensi: pengguna yang belum pernah masuk di HP itu tidak bisa membuka
    data lokalnya selama server mati.
  - K3: data langganan lokal tidak dihapus saat keluar, karena belum ada di server sebelum B.3.
    Konsekuensi: sebelum B.3, akun lain yang masuk di HP yang sama melihat data lokal yang
    sama. Keputusan final dipindah ke B.3. **Digantikan S7** (entri B.3.0); tetap berlaku
    untuk sesi berakhir (401).
  - K4: kedaluwarsa token tidak dicek di HP; hanya 401 `UNAUTHORIZED` dari server yang
    mengeluarkan pengguna. Pengguna offline lebih dari 7 hari tidak terkunci dari datanya.
  - K5: izin HTTP Android hanya `localhost`, `127.0.0.1`, `10.0.2.2` (emulator); HP Android
    asli ditambahkan per IP bila benar-benar dipakai.
  - K6: form daftar tanpa kolom "Ulangi password"; diganti tombol mata.
  - K7: hotspot iPhone memberi IP `172.20.10.x`, hotspot Android berubah-ubah. Tidak mengubah
    rencana karena alamat diatur lewat `--dart-define`.
- Lingkungan kerja: Mac dan iPhone tersambung lewat hotspot, sehingga IP Mac berubah-ubah
  setiap tersambung ulang. Karena itu IP tidak pernah disimpan di repo: `scripts/run_device.sh`
  (B.2.1) membaca IP saat dijalankan, dan IP dicek ulang sebelum setiap demo. Build debug di
  iPhone iOS 27 tertutup saat pindah ke latar belakang (MTR 1.6), jadi demo di iPhone memakai
  `./scripts/run_device.sh --release`.
- Catatan untuk sesi berikutnya: aturan sementara sampai 7.4 ditutup: jangan memasang atau
  menjalankan build apa pun di iPhone asli; uji B.2 hanya di iOS Simulator dan emulator
  Android. B.2.1 mengubah `pubspec.yaml`, `ios/Runner/Info.plist`, dan source set debug
  Android; perubahan signing 7.4(a) tetap tidak di-commit.

### 2026-12-09 — Tugas 7.4 (berjalan): pengingat sungguhan di build release (7.4 (c))
- Yang dibuat/diubah: `docs/manual_test_reminders.md` putaran 8 (B6 hasil, B7–B8 disiapkan)
  dan 6.1-4; `docs/acceptance_test_mvp.md` US-04 AC1 dan US-12 AC2 menjadi ✅, ringkasan
  Putaran B. Tanpa perubahan kode.
- Hasil: tiga pengingat (Netflix H-3, trial Canva H-2, trial Duolingo hari terakhir) tampil
  9 Des 2026 pukul 09.00 di iPhone asli, build release, tanpa aplikasi dibuka sejak 8 Des.
  Mengetuk notifikasi membuka aplikasi dari keadaan tertutup tanpa crash (6.1-4 kini teruji
  dari keadaan tertutup). Matriks AC: ✅ 22 · ◐ 1.
- BR-07 di build release (US-04 AC5): banner muncul sendiri saat izin dimatikan (B7 =
  6.4a-5) dan hilang sendiri saat izin dinyalakan lewat "Buka pengaturan" (B8 = 6.4a-4), tanpa
  dialog dan tanpa aplikasi dimulai ulang. Uji tambahan B7a: "Tes BR07" (Rp10.000, ditagih
  13 Des 2026, pengingat 3 hari) ditambahkan saat izin mati.
- Keputusan penting dan alasannya: pengingat Canva 11 Des tidak dipakai sebagai bukti
  penjadwalan ulang, karena sudah tercatat sebelum izin dimatikan dan iOS hanya menahannya.
  Jadwal yang dibuat saat izin ditolak tidak tercatat di iOS, jadi notifikasi Tes BR07
  10 Des 2026 pukul 09.00 (B9) hanya tampil bila aplikasi menjadwalkan ulang setelah izin
  dinyalakan. Dokumen 7.4 di-commit sekarang supaya B.2 bisa dimulai tanpa mencampur
  perubahan; 7.4 belum dicentang.
- Catatan untuk sesi berikutnya: setelah B9 tampil, tutup 7.4 dengan commit kecil: US-04 AC5
  ✅, centang 7.4 di roadmap, hapus langganan Tes BR07 dari iPhone. Bila B9 tidak tampil,
  selidiki `refresh()` di `notificationPermissionStatusProvider` sebelum menutup 7.4.

### 2026-12-08 — Tugas 7.4 (berjalan): persiapan iPhone asli
- Yang dibuat/diubah: `docs/manual_test_reminders.md` bagian 1.6 (persiapan iPhone asli).
  Di luar repo: Xcode di-update ke 27.2 (iPhone memakai iOS 27.2.1); hook lokal
  `.git/hooks/pre-commit` yang menolak `DEVELOPMENT_TEAM = <Team ID>`; karantina dicabut dari artefak iOS
  Flutter.
- Keputusan penting dan alasannya: Team ID tidak di-commit karena repo publik. Setelah signing
  pertama di Xcode, `project.pbxproj` dikembalikan dengan `git restore`, dan `flutter run`
  terbukti tetap bisa menandatangani dengan sertifikat di Keychain. Perubahan `objectVersion`
  54 → 60 dari Xcode 27 juga tidak di-commit.
- Masalah dan perbaikan: `flutter run` gagal tersambung ke aplikasi (`Connection refused` ke
  `127.0.0.1`), `iproxy` exit 137, dan macOS menampilkan dialog "“iproxy” Not Opened". Penyebabnya
  karantina Gatekeeper pada artefak iOS Flutter dari Homebrew (ditandatangani FLUTTER.IO LLC,
  tidak dinotarisasi). Perbaikan:
  `xattr -dr com.apple.quarantine libusbmuxd libimobiledevice libimobiledeviceglue libplist openssl ios-deploy`
  di `/opt/homebrew/share/flutter/bin/cache/artifacts`.
- Catatan untuk sesi berikutnya: ulangi perbaikan karantina setelah upgrade Flutter atau
  `flutter precache`. Commit dokumen dilakukan setelah 7.4 selesai.

### 2026-11-28 — Persiapan repo publik (tugas MVVM, di luar roadmap)
- Yang dibuat/diubah:
  - Riwayat ditulis ulang dengan `git filter-repo`: `docs/source/` dihapus dari semua commit,
    email penulis diganti ke noreply GitHub. Hash commit lama tidak berlaku lagi.
  - `.gitignore`: `/docs/source/`. `AGENTS.md` dan `requirements.md`: catatan bahwa PDF asal
    hanya lokal.
  - `README.md`: ganti template Flutter dengan penjelasan MVVM, padanan provider → Riverpod,
    entitas/repository, layar, dan cara menjalankan. Bagian Reflection masih placeholder.
- Keputusan penting dan alasannya: PDF di `docs/source/` memuat nama dan NIM orang lain, jadi
  repo publik dibuat baru (`substrack`); repo lama tetap privat sebagai cadangan, ditambah
  mirror lokal di `~/Documents/project/_arsip_docs_source/`.
- Catatan untuk sesi berikutnya: jangan push dari cadangan lama ke repo publik. Email repo ini
  diatur lokal ke noreply GitHub.

### 2026-11-28 — Tugas 7.5b: R4 petunjuk langganan pertama
- Yang dibuat/diubah:
  - `settings_service.dart`: kunci bool `has_saved_subscription`, `hasSavedSubscription()`,
    `markSubscriptionSaved()`. Penanda hanya pernah diisi `true`, tidak pernah dihapus.
  - `subscription_form_view_model.dart`: `save` mengisi penanda setelah `add` berhasil (mode
    tambah saja). Gagal menulis penanda diabaikan lewat `AsyncValue.guard`: simpan tetap
    `true` dan form tetap ditutup.
  - `dashboard_view_model.dart`: `.map` → `.asyncMap` untuk membaca penanda;
    `DashboardSummary.showFirstSubscriptionHint` = daftar kosong dan penanda belum ada.
    Penanda gagal dibaca/ditulis dianggap sudah ada, jadi ringkasan tetap tampil (bukan
    ErrorView).
  - `dashboard_screen.dart`: petunjuk di atas tombol "Tambah langganan" (`bodyMedium`, warna
    `primary`); teks EmptyView kembali ke "Tambahkan langganan untuk melihat total
    pengeluaranmu." supaya tidak dobel.
  - Test: `settings_service_test`, `subscription_form_view_model_test` (grup penanda),
    `dashboard_view_model_test` (grup petunjuk, termasuk pengguna lama dan error),
    `dashboard_screen_test` (tampil, hilang setelah simpan lewat form asli, tetap hilang setelah
    semua dihapus, penanda gagal dibaca), `fake_settings_service.dart` (penanda dan error),
    skenario "Dashboard kosong" di `app_scenarios.dart` memastikan petunjuk ikut tampil.
- Keputusan penting dan alasannya:
  - Pengguna lama: Dashboard mengisi penanda saat melihat daftar tidak kosong tanpa penanda.
    Dashboard tab pertama, jadi terjadi saat aplikasi pertama dibuka setelah update. Pengguna
    lama yang sudah menghapus semua data sebelum update tetap melihat petunjuk sampai simpan.
  - Petunjuk hanya pelengkap, jadi error penanda tidak boleh menjatuhkan Dashboard atau
    menahan pengguna di form (diminta saat persetujuan).
- Uji manual (Simulator kedua yang bersih, iPhone 16 iOS 18.6, data iPhone 16e tidak
  disentuh): pemasangan pertama, simpan pertama, hapus semua, tutup-buka lagi, dan mode gelap
  lulus. Uji pengguna lama dilewati karena sudah ditutup unit test.
- Catatan untuk sesi berikutnya:
  - Setelah `asyncMap`, ringkasan baru bisa tiba satu frame kemudian di widget test; test
    petunjuk memakai `pumpAndSettle()` setelah `emit`. Test Dashboard lama tetap lulus dengan
    satu `pump()`. Waktu: `dashboard_screen_test` ±3,9 s; seluruh `flutter test` ±18 s; test
    yang sengaja gagal selesai dalam ±5,5 s (tidak menggantung).
  - `text_scale_test` hanya berjalan di mode terang; mode gelap hanya di
    `accessibility_test` (kontras, area sentuh).

### 2026-11-28 — Catatan tugas lanjutan (di luar 7.5, belum dijadwalkan)
- Proses test menggantung di teardown bila ada test yang gagal. Terlihat di 7.5: "alur trial:
  tambah → detail → Ubah → simpan" gagal dalam ±4 detik, tetapi proses `flutter test` tidak
  selesai (±10 menit di run penuh). Dugaan, belum dibuktikan: `addTearDown(db.close)` menunggu
  stream Drift yang masih punya pendengar karena aplikasi masih terpasang saat test berhenti di
  tengah (pola yang sama tercatat di `test/helpers/app_scenarios.dart`). Langkah berikutnya:
  sengaja gagalkan test itu, pastikan penyebabnya, lalu perbaiki teardown supaya test yang
  gagal langsung dilaporkan gagal, bukan menggantung.
- Usulan: tombol Simpan di test form dicapai dengan `tester.scrollUntilVisible`, bukan dengan
  menaikkan tinggi layar test (7.5 menaikkan 1000 → 1200 dp). Tinggi layar harus dinaikkan
  lagi setiap form bertambah panjang; scroll juga lebih mirip cara pengguna mencapai tombol.

### 2026-11-27 — Tugas 7.5: refinement hasil usability testing
- Yang dibuat/diubah:
  - R1: `trial_toggle_row.dart` baru (baris Free trial berlatar `surfaceContainerLow`, sudut
    12), dipasang sebagai elemen pertama form di `subscription_form_screen.dart`; keterangan
    "Nyalakan bila layanan ini masih dalam masa free trial".
  - R2: getter `paymentQuickPicks` dan `trialEndQuickPicks` di `SubscriptionFormState`
    (`subscription_form_view_model.dart`), widget chip `date_quick_picks.dart` baru, dipasang
    di bawah kolom tanggal tagihan dan kolom Trial berakhir (`trial_period_fields.dart`).
  - R3: `dashboard_totals_card.dart` — "setara … per tahun" `bodyLarge`, "Dari langganan
    yang aktif saat ini" `bodyMedium`.
  - R4: hanya teks EmptyView Dashboard kosong di `dashboard_screen.dart`.
  - Test: `subscription_form_view_model_test.dart` (grup pilihan cepat),
    `subscription_form_screen_test.dart` (baris trial, chip, mode ubah), `app_scenarios.dart`
    (skenario "Form tambah mingguan" dan "Form ubah trial"; `setPhoneSize` diberi `widthDp`),
    `text_scale_test.dart` (lebar 360 dp, huruf 130%).
- Keputusan penting dan alasannya:
  - Mode ubah (disetujui, pilihan A): sakelar diganti baris status tanpa sakelar ("Free
    trial" / "Langganan berbayar" + "Tidak bisa diganti saat mengubah"). Kunci BR-06 tetap;
    sakelar mati di posisi paling atas terlihat seperti tombol rusak.
  - Chip tidak menambah aturan: tanggal = dasar + N hari lewat `dateOnly`, lalu disaring
    `isPaymentDateAllowed` (BR-13, `nextPaymentDateRange`) atau `isTrialEndDateAllowed` +
    `TrialResolver.isValidTrialPeriod` (BR-06). Chip tidak valid tidak ditampilkan.
  - Chip di bawah teks bantuan/pesan error (disetujui), bukan di antaranya: teks bantuan di
    dalam `InputDecorator` diganti pesan error, jadi chip akan hilang saat tanggal kosong.
  - R2 butir 4 (Trial mulai otomatis hari ini) ternyata sudah berjalan sejak 5.1
    (`trialStartDate: today` di `build`); hanya ditambah test.
  - R4 tidak dikerjakan: tanpa penanda baru di penyimpanan.
  - Tinggi layar `pumpForm` dan test alur trial 1000 → 1200 dp, karena form trial lebih
    tinggi dan tombol Simpan tidak dibangun `ListView` di luar layar. Test "TRIAL: toggle
    terkunci" kini memeriksa baris status, bukan `Switch` (perilaku sengaja diubah).
- Tangkapan layar sebelum/sesudah (iPhone 16e, iOS 26, 1170 × 2532): `docs/screenshots/7.5/`
  `before/` dan `after/`, masing-masing 4 foto (form tambah sakelar mati, sakelar nyala, Dashboard
  berisi, form ubah trial), total 1,7 MB.
- Catatan untuk sesi berikutnya: `flutter run` dari worktree lain dengan bundle ID sama tidak
  mengganti aplikasi yang terpasang di Simulator; untuk berganti versi pakai
  `flutter build ios --simulator --debug` lalu `xcrun simctl install booted <Runner.app>`
  (data tetap ada). Tugas berikutnya 7.4.

### 2026-11-22 — Keputusan urutan setelah MVP dan lingkungan backend (docs)
- Yang dibuat/diubah: `docs/roadmap.md` — bagian baru "Urutan setelah MVP" di bawah Fase 7,
  catatan lingkungan backend di Tahap 2, catatan R2.1 disesuaikan (sebelumnya "dikerjakan
  pertama setelah MVP", bertentangan dengan urutan bagian).
- Keputusan penting dan alasannya:
  - Setelah 7.4: Tahap 2 (B.1, B.2, B.3) lebih dulu, lalu Rilis 2 mulai dari R2.1. Fitur akun
    (US-01) adalah target pengumpulan final project dan pekerjaan terbesar; R2.1 kecil, tidak
    mengubah database, dan bisa disisipkan kapan saja.
  - Backend (Spring Boot + MySQL) hanya berjalan lokal di MacBook, tanpa hosting; penilaian
    lewat presentasi. Konsekuensi untuk Tahap 2: alamat server diatur dari satu tempat
    (iOS Simulator `localhost`, emulator Android `10.0.2.2`, iPhone asli IP MacBook), HTTP
    tanpa HTTPS hanya untuk alamat lokal saat pengembangan, dan aplikasi tetap berfungsi
    offline bila server mati.
- Catatan untuk sesi berikutnya: tugas berikutnya tetap 7.4.

### 2026-11-20 — Tugas 7.3: uji ulang acceptance criteria MVP
- Yang dibuat/diubah:
  - `docs/acceptance_test_mvp.md` baru: matriks keterlacakan untuk 23 AC (US-02, 04, 05, 07, 12)
    → bukti otomatis → bukti manual → status, plus uji manual AT-01 – AT-14 dengan data dan
    total per langkah. Sebelum AT: 6 AC ✅, 17 AC ◐, 0 AC ✗.
  - Hasil uji manual 20 Nov 2026 di emulator Android API 36: AT-01 – AT-13 lulus semua, termasuk
    semua angka total dan alarm `dumpsys` (setelah AT-10: 22 Nov, 23 Nov, 8 Des, 12 Des; setelah
    AT-13 pada tanggal emulator 26 Nov: 29 Nov, 8 Des, 12 Des, 22 Des; semua 09.00). AT-14
    (opsional) tidak dijalankan. Tanpa temuan.
  - Status akhir matriks: 20 AC ✅, 3 AC ◐, 0 AC ✗.
  - Test baru: `scheduling_subscription_repository_test` › "siklus diubah: jadwal diganti
    dengan ID yang sama" (US-05 AC4); `cost_calculator_test` › "empat siklus sekaligus
    (patokan AT-05)" (US-07 AC1); `subscription_form_screen_test` › "alur penuh: ubah biaya →
    daftar dan dashboard menampilkan biaya baru" (US-05 AC1, US-07 AC3). Ketiganya lulus tanpa
    mengubah `lib/`.
  - `docs/manual_test_reminders.md`: OPS-5 dan OPS-6 merujuk ke AT-14 dan AT-13.
- Keputusan penting dan alasannya:
  - US-07 AC3 "membatalkan": di tahap 1, perubahan total dibuktikan lewat tambah, ubah, dan
    hapus. Pembatalan ACTIVE menunggu R2.3 (US-06). Teks AC tidak diubah.
  - US-04 AC1 dan US-12 AC2 berstatus "◐, ditunda ke 7.4 (c)". AT-14 opsional karena jendela
    inexact sampai 1 jam. AT-13 (konversi trial) wajib.
  - AT hanya di emulator Android. Logikanya lintas platform, dan tampilan iOS sudah diuji di 6.5
    dan 7.1.
  - US-02 AC1: siklus punya bawaan sehingga tidak bisa kosong. US-12 AC5: di mode tambah,
    rentang date picker sudah mencegah tanggal berakhir sebelum tanggal mulai; pesan
    validasinya hanya terbukti lewat test.
- Catatan untuk sesi berikutnya: tiga AC yang masih ◐ dicek di 7.4: US-04 AC1 dan US-12 AC2
  (pengingat sungguhan pukul 09.00, 7.4 (c)) dan tombol "Buka pengaturan" iOS di US-04 AC5
  (7.4 (b)). Setelah 7.4, perbarui status ketiganya di `docs/acceptance_test_mvp.md`.

### 2026-11-20 — Tugas 7.1: polesan UI (state, mode gelap, area sentuh, ukuran huruf)
- Audit dulu dengan test sementara di semua layar (Android/iOS × terang/gelap × huruf 1.0/1.3/2.0).
  Temuan: segmen Cupertino hanya 31–36 dp; loading/error Pengaturan tidak memakai widget
  bersama; nama langganan terpotong di kartu dan di AppBar detail; label segmen Material
  pecah dua baris pada huruf 200%. Tidak ada warna hardcoded di `lib/ui` dan semua layar lolos
  uji kontras di kedua mode.
- Yang dibuat/diubah:
  - `adaptive_segmented_control.dart`: segmen iOS minimal 48 dp, konstanta `height` (52);
    Material tanpa ikon centang (`showSelectedIcon: false`).
  - `subscription_list_screen.dart`: tinggi area segmen di AppBar mengikuti `height` + 8.
  - `default_reminder_section.dart` + `retry()` di `default_reminder_view_model.dart`:
    `LoadingView` dan `ErrorView` dengan "Coba lagi".
  - `subscription_card.dart`: nama maksimal 2 baris.
  - `subscription_detail_screen.dart`: AppBar "Detail langganan", nama lengkap jadi judul
    (`headlineSmall`, semantics header) di isi layar; teks tombol batalkan trial rata tengah.
  - `subscription_form_screen.dart`: `isExpanded: true` di tiga dropdown.
  - `app_theme.dart`: seedColor #4F46E5 → #5C34E5 (sama dengan ikon), varian tonalSpot bawaan.
  - Test baru: `test/ui/accessibility_test.dart` (56: 14 kondisi layar × terang/gelap ×
    Android/iOS), `test/ui/text_scale_test.dart` (84: 14 kondisi × {130% dan 200% setinggi
    3000 dp, 200% setinggi HP 852 dp} × Android/iOS; semua lulus tanpa perbaikan tambahan),
    helper `test/helpers/app_scenarios.dart` dan `test/helpers/test_fonts.dart`. Tambahan di
    test detail, Pengaturan, dan ViewModel pengingat bawaan; `readError` di
    `FakeSettingsService`.
- Keputusan penting dan alasannya:
  - Area sentuh 48 dp juga di iOS (NFR-04), bukan 44 dp standar Apple.
  - seedColor #5C34E5 adalah keputusan audit 7.1 (pilihan B: varian tonalSpot bawaan), bukan
    sisa tugas 7.2: angka sama dengan ikon, perubahan warna hampir tak terlihat, kontras tidak
    berubah. Varian `fidelity` ditolak (tampilan berubah banyak, kontras kartu total turun ke
    4,56).
  - Detail langganan: AppBar "Detail langganan", nama lengkap jadi judul isi layar (disetujui).
  - Test huruf 200% juga dijalankan setinggi HP asli (852 dp), karena layar 3000 dp hanya
    menangkap overflow ke samping, bukan ke bawah di bagian yang tidak bisa di-scroll.
  - Dialog iOS dikecualikan dari `textContrastGuideline`: tombol "Hapus" memakai `systemRed`
    bawaan Apple, dan blur latarnya tidak digambar di test.
  - Test ukuran huruf memakai Roboto dari cache SDK (`$FLUTTER_ROOT/bin/cache/artifacts/
    material_fonts`), bukan Ahem: huruf kotak Ahem ±1,8× lebih lebar dan melaporkan overflow
    palsu (form meluber 117 px dengan Ahem, tidak dengan Roboto). Tanpa paket baru.
  - Repository palsu di helper ditutup tanpa ditunggu (`unawaited`): bila ditunggu, test yang
    gagal menggantung sampai timeout, bukan gagal.
- Uji manual di iOS Simulator (2026-11-20): lulus. Segmented control 48 dp di tab Langganan
  dan Pengaturan; layar Detail (AppBar "Detail langganan", nama lengkap sebagai judul isi);
  nama 2 baris di daftar; warna tema; huruf ukuran terbesar tanpa overflow (tombol batalkan
  trial, teks pengingat di form, dan tombol Simpan tetap terbaca dan terjangkau); mode gelap.
- Catatan untuk sesi berikutnya:
  - Font iOS di test diganti Roboto (SF Pro tidak boleh disalin), jadi lebar teks iOS di test
    hanya mendekati.

### 2026-11-20 — Tugas 7.2: nama, ikon, dan splash aplikasi
- Yang dibuat/diubah:
  - Nama tampil "SubsTrack": `AndroidManifest.xml` (`android:label`), `ios/Runner/Info.plist`
    (`CFBundleDisplayName`, `CFBundleName`), `lib/app.dart` (`title`, tampil di recent apps
    Android), petunjuk banner dan snackbar `reminder_permission_banner.dart` beserta
    `dashboard_screen_test.dart`, `README.md`, nama aplikasi di
    `docs/manual_test_reminders.md`. Aturan nama ditambahkan di `AGENTS.md`.
  - dev_dependencies baru (disetujui): `flutter_launcher_icons ^0.14.4`,
    `flutter_native_splash ^2.4.8`. Konfigurasi di `flutter_launcher_icons.yaml` dan
    `flutter_native_splash.yaml`; sumber gambar di `assets/icon/` (png + svg).
  - File hasil generate: ikon Android (mipmap, ikon adaptif `mipmap-anydpi-v26` dengan latar
    gambar), ikon iOS (`AppIcon.appiconset`), splash Android (launch_background, styles
    `values*`, `values-v31`, `values-night-v31`, `drawable-*`) dan iOS (`LaunchImage`,
    `LaunchBackground`, `LaunchScreen.storyboard`).
- Keputusan penting dan alasannya:
  - Splash #5C34E5 juga di mode gelap (ditulis eksplisit lewat `color_dark`): logo putih dan
    oranye terbaca di kedua mode, dan warna merek tetap sama.
  - `adaptive_icon_foreground_inset: 0`: logo di `app_icon_foreground.png` sudah berada di area
    aman (jari-jari 276 dari 313 px), dan inset bawaan 16% akan mengecilkannya lagi.
  - Perubahan generator yang dibuang: `flutter_launcher_icons` menulis
    `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = AppIcon` di
    `project.pbxproj` (seharusnya YES/NO), dan `flutter_native_splash` menulis ulang
    indentasi seluruh `Info.plist` hanya untuk menambah `UIStatusBarHidden = false` (nilai
    bawaan). Keduanya dikembalikan. **Setelah menjalankan ulang generator, cek dan buang lagi
    perubahan itu.**
  - Nama database Drift, applicationId, dan bundle ID tidak diubah supaya data lama tetap ada.
  - `pubspec.lock`: paket transitif `cli_util` turun dari 0.6.0 ke 0.4.2 karena
    `flutter_launcher_icons` membutuhkan 0.4.x. Hanya alat dev, tidak masuk aplikasi.
- Uji manual (20 Nov 2026, iOS Simulator dan emulator Android API 36): lulus. Ikon, splash
  (termasuk mode gelap), nama SubsTrack di launcher, Settings, dan recent apps, serta petunjuk
  banner cocok dengan nama di pengaturan HP. `dart run build_runner build` tetap normal
  setelah `cli_util` 0.4.2.

### 2026-11-19 — Tugas 6.6: tindak lanjut temuan uji 6.5
- Yang dibuat/diubah:
  - (a) Penyelidikan 6.4a-3 iOS, tanpa perubahan kode. Hasilnya di
    `docs/manual_test_reminders.md` bagian 4: plugin 23.0.2 memakai
    `UIApplicationOpenNotificationSettingsURLString` (iOS 15.4+) dengan cadangan
    `UIApplicationOpenSettingsURLString`; `openURL` tetap melapor berhasil walau yang terbuka
    halaman utama Settings, jadi kasus ini tidak bisa dideteksi aplikasi. Dugaan (keyakinan
    sedang): Settings belum mengenali aplikasi yang baru dipasang ulang.
  - (b) `reminder_permission_banner.dart`: petunjuk umum di banner ("Bila halaman notifikasi
    tidak langsung terbuka, cari Subscription Tracker di pengaturan notifikasi HP.") dan
    snackbar `settingsUnavailable` diselaraskan. `dashboard_screen_test.dart` disesuaikan.
  - Roadmap: poin nama dan ikon aplikasi (dulu 6.6 (c), (d)) dipindah ke 7.2, jadi rujukan
    "→ 6.6 (c), (d)" di entri 6.5 kini berarti 7.2. Tugas baru 7.4 "Uji di perangkat asli".
- Keputusan penting dan alasannya: petunjuk memakai satu teks umum tanpa nama menu, karena
  nama menu berbeda antar bahasa HP (iOS Indonesia: "Pemberitahuan") dan antar merek Android
  ("Setelan"/"Pengaturan"). Tidak menulis kode native sendiri: `openSettingsURLString`
  menurut laporan forum punya masalah yang sama.
- Catatan untuk sesi berikutnya: 6.6 (a) belum diverifikasi di iPhone sungguhan → 7.4 (b).
  Sampai 7.2 selesai, nama aplikasi di Android masih "subscription_tracker", jadi petunjuk
  "cari Subscription Tracker" belum cocok di Android.

### 2026-11-19 — Tugas 6.5: uji manual fitur pengingat
- Yang dibuat/diubah: `docs/manual_test_reminders.md` (daftar uji, hasil Android dan iOS,
  temuan di bagian 4); tugas 6.6 di roadmap untuk tindak lanjut temuan.
- Hasil (Android: emulator Android 16, 18 Nov 2026; iOS: iOS Simulator, 19 Nov 2026):

  | Putaran | iOS | Android |
  |---|---|---|
  | 1 — 6.2b-A | ✅ 6/6 | ✅ 6/6 |
  | 2 — 6.2a, 6.4b, 6.3, 6.1 | versi ringkas: ✅ 14/23, 9 dilewati | ✅ 27/27 |
  | 3 — 6.2b-B + 6.4a | ✅ 7/8, ❌ 6.4a-3 | ✅ 8/8 |
  | 4 — 6.2b-C | ✅ 2/2 | ✅ 2/2 |
  | 5 — izin dari pengaturan HP | — | ✅ 2/2 |
  | 6 — opsional | — | belum dikerjakan |

  Skenario iOS yang dilewati (6.2a-1, 6.2a-5, 6.2a-6, 6.4b-2–6, 6.4b-8) menguji logika Dart
  lintas platform yang sudah lulus di Android dan dijaga unit test.
- Temuan:
  - **6.4a-3 iOS ❌:** "Buka pengaturan" kadang membuka halaman Notifications aplikasi, kadang
    halaman utama Settings, tanpa pola yang jelas (lihat rincian di bagian 4). Penyebab belum
    diketahui → 6.6 (a), (b).
  - **6.4a-2 iOS:** daftar terjadwal kosong setelah izin ditolak; Android tetap menyimpan alarm
    walau izin mati. Keduanya sesuai harapan.
  - **Build debug iOS 14+** tidak bisa dibuka dari ikon atau dari notifikasi setelah ditutup:
    buka lagi lewat `flutter run`, kembali dari Settings lewat "◀ Subscription Tracker" atau
    app switcher. 6.1-4 di iOS diuji saat aplikasi di latar belakang.
  - **Android:** alarm inexact berjendela sampai 1 jam (`window=+1h`), bukan beberapa menit;
    teks dokumen sudah diseragamkan.
  - Nama aplikasi Android masih "subscription_tracker" dan ikon masih logo Flutter → 6.6 (c),
    (d).
- Catatan untuk sesi berikutnya: kerjakan 6.6. Poin (c) dan (d) beririsan dengan 7.2 (ikon,
  nama aplikasi, splash); bila 6.6 selesai lebih dulu, 7.2 tinggal splash.

### 2026-11-18 — Tugas 6.4b: pengingat bawaan di Pengaturan
- Yang dibuat/diubah:
  - `lib/data/services/settings_service.dart` baru + `settingsServiceProvider`: kunci
    `default_reminder_days_before` (int). Belum diatur → 3; `0` = mati; nilai rusak → 3.
  - `ReminderPlanner.adjustReminderDays` (BR-04): logika "turunkan ke pilihan sah terbesar"
    dipindah dari `setBillingPeriod` agar bisa dipakai ulang; ada unit test.
  - `SubscriptionFormViewModel`: mode tambah menunggu nilai bawaan di `build`;
    state baru `defaultReminderDays` dan `isReminderChosen`.
  - `DefaultReminderViewModel` + `DefaultReminderSection` (AdaptiveSegmentedControl
    1/3/7 hari/Mati) di layar Pengaturan, tampil juga di build release.
  - BR-06 di `requirements.md`: trial baru menyimpan pengingat bawaan yang sudah disesuaikan.
  - Test baru: `settings_service_test`, `default_reminder_view_model_test`,
    `fake_settings_service`; tambahan di test planner, form VM/screen, dan settings screen.
- Keputusan penting dan alasannya:
  - Nilai bawaan dibaca di dalam `build` (async) sebelum state pertama dibuat, sehingga form
    loading sampai nilai siap dan nilai yang datang terlambat tidak bisa menimpa pilihan.
    Dibaca sekali (`ref.read`): mengganti pengaturan tidak mengubah form yang sedang terbuka.
  - Selama pengguna belum memilih pengingat, ganti siklus menghitung ulang dari bawaan
    (7 → 3 di mingguan → 7 di bulanan). Setelah memilih, perilaku lama (hanya diturunkan).
  - Mode ubah tidak memakai bawaan; mengganti pengaturan tidak menjadwalkan ulang apa pun.
  - Pengaturan boleh 7 walaupun mingguan menolaknya; form yang menyesuaikan per siklus.
- Uji manual iOS Simulator (2026-11-18): langkah 1–8 lulus (segmen gaya iOS, bawaan 7 di
  form, mingguan → 3 → bulanan 7, pilihan sendiri tetap, mode ubah tidak terpengaruh, trial
  H-2/H-0 terjadwal, Mati bertahan setelah restart, jadwal lama tidak berubah). Langkah 6
  sempat kosong karena izin notifikasi masih mati dari uji 6.4a; setelah izin dinyalakan lewat
  banner, jadwal trial langsung terisi tanpa simpan ulang (jadwal ulang 6.4a berjalan).
- Catatan untuk sesi berikutnya: uji manual pengingat harus dimulai dengan izin notifikasi
  menyala; kalau tidak, daftar notifikasi terjadwal kosong dan terlihat seperti bug. Lanjut 6.5.

### 2026-11-17 — Sela sebelum 6.4b: "Pengaturan HP" dan helper override test
- Yang dibuat/diubah:
  - `settings_screen.dart`: snackbar notifikasi uji kini "Aktifkan di Pengaturan HP." (huruf
    besar, sama dengan banner); test-nya disesuaikan.
  - `test/helpers/test_providers.dart` baru: `createTestContainer()` dan `testProviderScope()`
    dengan bawaan `FakeNotificationService`, `FakeNotificationPermissionService`, Drift
    in-memory (dibuat saat dibaca, `closeStreamsSynchronously`, ditutup lewat `ref.onDispose`)
    dan shared_preferences kosong. Diganti lewat parameter `notifications:`, `permission:`,
    `database:`, `sharedPreferences:`; override lain lewat `overrides:`, plus `retry:`.
    `setTestSharedPreferences()` satu-satunya pemanggil `SharedPreferences.setMockInitialValues`.
  - 17 file test yang memakai ProviderContainer/ProviderScope dipindah ke helper, ditambah
    `notification_permission_service_test.dart` yang kini memakai `setTestSharedPreferences`.
- Keputusan penting dan alasannya: layanan platform diganti lewat parameter bernama, bukan
  `overrides`, karena Riverpod menolak provider yang di-override dua kali. Test yang dulu
  memakai `NotificationPermissionService` asli (smoke, app_shell, settings_screen, test
  aplikasi penuh di form/detail screen) kini menyatakannya eksplisit, jadi yang diuji tetap
  sama. Assertion tidak diubah selain teks snackbar; jumlah test tetap 493.
- Catatan untuk sesi berikutnya: test baru yang butuh provider wajib memakai helper ini.
  `Override` diimpor dari `package:flutter_riverpod/misc.dart`; typedef `Retry` tidak publik,
  jadi parameter `retry` ditulis sebagai tipe fungsi.

### 2026-11-17 — Tugas 6.4a: Banner izin ditolak di dashboard
- Yang dibuat/diubah:
  - `notification_permission_service.dart`: `requestPermissionOnce()` kini mengembalikan
    `PermissionRequestResult` (`granted`, `denied` = dialog baru saja ditolak,
    `previouslyDenied` = dialog sudah dijawab sebelumnya, `failed`), bukan `bool`. Pemanggil:
    form (hasil tetap diabaikan) dan Settings ViewModel (`!isGranted` → `permissionDenied`).
  - `NotificationService.openNotificationSettings()` + implementasi lewat
    `openAppNotificationSettings()` milik flutter_local_notifications 23 (tanpa paket baru).
  - `ReminderPlanner.hasReminders()`: TRIAL selalu, ACTIVE bila `reminderDaysBefore != null`,
    status lain tidak. Form ViewModel memakainya (menggantikan `_hasReminders`); perilaku form
    tetap sama karena form hanya menyimpan ACTIVE/TRIAL.
  - `lib/ui/core/notification_permission_status_provider.dart` baru (`keepAlive`): nilai awal
    dari `areNotificationsEnabled()`; `refresh()` dipanggil di `onResume` (`app.dart`) dan
    menjadwalkan ulang (`rescheduleAll`, antrean bersama) hanya bila nilai sebelumnya `false`
    dan baru `true`. Nilai lama dibaca setelah `await`, supaya dua refresh bersamaan hanya
    menjadwalkan ulang sekali. Error dicatat; nilai lama tetap.
  - `reminder_banner_view_model.dart` (StreamNotifier<bool> + `enableReminders()`),
    `reminder_permission_banner.dart` (Card `errorContainer`, tanpa tombol tutup), dan
    `dashboard_screen.dart` (banner di urutan paling atas).
  - Test: `notification_permission_status_provider_test.dart` dan
    `reminder_banner_view_model_test.dart` baru; grup `hasReminders` di
    `reminder_planner_test.dart`; grup banner di `dashboard_screen_test.dart` (kini juga
    meng-override notifikasi dan izin palsu; sebelumnya plugin asli ikut dibuat dan diam-diam
    error). Harapan `bool` di `notification_permission_service_test.dart` diganti nilai enum
    (perubahan tipe yang disengaja, skenario tidak berubah); `settings_view_model_test.dart`
    kini menguji `denied` dan `previouslyDenied`. Fake: `FakeNotificationPermissionService.result`
    menggantikan `granted`; `FakeNotificationService` ditambah `openSettingsResult`,
    `openSettingsError`, `openSettingsCalls`, dan `enabledCheckError`.
  - Dokumen: requirements BR-07 (keputusan banner), architecture bagian 2 dan 6 langkah 6,
    roadmap (6.4 dipecah 6.4a/6.4b, exact alarm ditunda).
- Keputusan penting dan alasannya (disetujui):
  - Banner hanya bila ada langganan yang benar-benar mendapat pengingat; PAUSED/CANCELLED/
    EXPIRED tidak dihitung walaupun `reminderDaysBefore` terisi (US-04 AC3).
  - Tombol banner: dialog yang baru saja ditolak tidak langsung disusul Settings; Settings hanya
    untuk `previouslyDenied`. `failed` → snackbar "Coba lagi", Settings tidak dibuka.
  - Banner tanpa tombol tutup. Exact alarm ditunda: Android 12–13 sudah mengizinkannya otomatis,
    inexact cukup untuk pengingat H-1/H-3/H-7, dan tidak bisa diuji di iOS.
  - Saat dialog izin di form memicu resume, `rescheduleAll` bisa masuk antrean sebelum `add`
    dari form. Aman karena snapshot dibaca di dalam antrean, dan langganan yang dulu disimpan
    tanpa izin ikut dijadwalkan.
- Catatan untuk sesi berikutnya:
  - 6.4b: jarak pengingat bawaan (`settings_service.dart`, shared_preferences); bawaan form
    sekarang `reminderDaysBefore = 3` di `SubscriptionFormState`.
  - Belum diuji di Android: `POST_NOTIFICATIONS` ditolak di Android 13+, halaman cadangan info
    aplikasi, Android ≤12 dengan notifikasi dimatikan manual, dan apakah dialog izin Android
    memicu `onResume` (masuk 6.5).
- Uji manual (iOS Simulator, oleh pengguna, 2026-11-17): langkah 1–6 lulus. Banner hilang
  sendiri setelah izin dinyalakan di Settings, dan jadwal langsung terisi tanpa tutup paksa.
- Cek sapaan: semua teks aplikasi memakai "kamu"/"-mu" atau kalimat tanpa kata ganti; tidak ada
  "Anda". "Saya sudah membatalkan trial ini" orang pertama (suara pengguna, teks BR-06), jadi
  tetap.

### 2026-11-17 — Tugas 6.3: Jadwal ulang semua pengingat saat aplikasi dibuka
- Yang dibuat/diubah:
  - `subscription_maintenance_service.dart`: `run()` memanggil `rescheduleAll()` setelah
    konversi (BR-06) dan roll-forward (BR-03). `rescheduleAll` membaca ulang data, melewati
    langganan yang ditolak `planFor` (`ArgumentError`), memilih 64 terdekat lewat `planAll`
    (BR-11), membatalkan ID ≥ 10 di `pendingNotifications()` yang tidak ada di rencana, lalu
    menjadwalkan rencana. Error plugin per pengingat/pembatalan dicatat dan tidak menghentikan
    yang lain. Hasil `rescheduleAll`: `(scheduled, skipped, failed)`. Tipe hasil `run()` tetap
    `(updated, skipped)`, supaya `dailyMaintenanceProvider` dan test 5.3 tidak berubah
    (menyimpang sedikit dari rencana yang menambah `scheduled`/`failed` ke `run()`).
  - `lib/utils/serial_task_queue.dart` baru + `reminderScheduleQueueProvider` di
    `providers.dart`. Parameter wajib `queue` di `SchedulingSubscriptionRepository` dan
    `SubscriptionMaintenanceService`.
  - Test: `serial_task_queue_test.dart` baru; grup baru di
    `subscription_maintenance_service_test.dart` (konversi → slot tagihan, roll-forward, 70 → 64,
    jadwal basi, data rusak, gagal per ID, `pendingNotifications` gagal, izin tidak ada, dan
    race add/update/delete yang ditahan dengan `pendingGate`); fake
    `in_memory_subscription_repository.dart` baru (rutinitas kini membaca `watchAll().first` dua
    kali); `fake_notification_service.dart` ditambah `failingIds` dan `pendingGate`.
    `daily_maintenance_provider_test.dart` memakai fake baru dan override notifikasi; harapan
    `watchAllCount` 1/2 diganti 2/4 (kini 2 bacaan per rutinitas: konversi dan jadwal ulang).
    `scheduling_subscription_repository_test.dart` hanya ditambah `queue:`.
    `providers_test.dart`: antrean penghitung membuktikan repository dan service memakai
    provider antrean yang sama.
  - `subscription_form_screen_test.dart`: 4 test yang memakai aplikasi penuh kini menunggu
    rutinitas harian selesai (`_finishDailyMaintenance`) sebelum berinteraksi. Tanpa itu
    "alur trial" timeout: query Drift di `testWidgets` baru selesai saat `runAsync`, jadi
    `rescheduleAll` tertahan di antrean dan `update` dari form menunggu di belakangnya. Ini
    artefak lingkungan test (di aplikasi nyata query selesai dalam milidetik), tetapi
    menunjukkan efek antrean yang disengaja: simpan bisa menunggu rutinitas yang sedang jalan.
- Keputusan penting dan alasannya:
  - Selisih, bukan `cancelAll` (disetujui): `cancelAll` juga menghapus notifikasi yang sudah
    tampil dan notifikasi uji, serta meninggalkan jeda tanpa jadwal bila proses terputus.
  - Pemicu tetap saat dibuka + saat tanggal berganti (pilihan B, disetujui). Menjalankan di
    setiap resume ditolak karena dialog izin iOS memicu resume di tengah simpan form.
  - Race jadwal (dianalisis pengguna, terverifikasi di kode): tanpa antrean, `rescheduleAll`
    bisa membatalkan pengingat langganan yang baru disimpan, atau menjadwalkan ulang data lama
    setelah pengingat dimatikan/dihapus. Diselesaikan dengan `SerialTaskQueue`; snapshot dibaca
    di dalam antrean. Saat diverifikasi, test race gagal bila repository diberi antrean terpisah.
  - Batas waktu 5 detik di sisi pemanggil `SchedulingSubscriptionRepository` (disetujui):
    `add`/`update`/`delete` berhenti menunggu jadwal, mencatat `TimeoutException`, dan tetap
    mengembalikan data tersimpan. Tugasnya tetap di antrean (urutan aman); `SerialTaskQueue`
    tidak diubah. Batasan: tugas yang menggantung selamanya memacetkan antrean sampai aplikasi
    ditutup. Setiap simpan selesai setelah 5 detik tanpa jadwal baru, dan jadwal pulih lewat
    `rescheduleAll` saat aplikasi dibuka ulang. Test memakai `scheduleTimeout` 50 ms dan
    `scheduleGate` di fake notifikasi.
  - Langganan yang dikonversi/di-roll-forward dijadwalkan dua kali (repository lalu
    `rescheduleAll`); hasil akhirnya sama, biayanya kecil.
- Risiko yang diketahui (tidak ditangani): race **data** di loop konversi. `run()` menyimpan
  hasil konversi dari snapshot awal; kalau pengguna mengubah langganan yang sama di jeda itu,
  isiannya bisa tertimpa. Jendelanya hanya beberapa milidetik saat aplikasi dibuka, dan
  rutinitas aman diulang (hanya menyimpan yang berubah).
- Catatan untuk sesi berikutnya:
  - **6.4:** saat resume, jadwalkan ulang hanya bila izin berubah dari ditolak menjadi
    diizinkan (`areNotificationsEnabled`), lewat `rescheduleAll` (antrean yang sama). Sampai
    itu ada, izin yang dinyalakan lewat Settings baru berlaku saat aplikasi dibuka ulang atau
    tanggal berganti.
  - 6.2a (`add`/`update`) masih menjadwalkan tanpa batas 64; kelebihannya dirapikan saat
    aplikasi dibuka berikutnya.
- Uji manual (iOS Simulator, oleh pengguna, 2026-11-17): lulus. Form langsung tertutup tanpa
  jeda setelah simpan, dan jadwalnya muncul di "Lihat notifikasi terjadwal".

### 2026-11-17 — Tugas 6.2b: Izin notifikasi hanya diminta sekali
- Yang dibuat/diubah:
  - `lib/data/services/notification_permission_service.dart`: `NotificationPermissionService`
    dengan `requestPermissionOnce()` (BR-07). Kalau sudah diizinkan, langsung `true` tanpa
    dialog. Kalau penanda `notification_permission_requested` di shared_preferences sudah ada,
    `false` tanpa dialog. Selain itu dialog tampil dan penanda ditulis setelah dijawab. Error
    plugin (`Exception`) dicatat dengan `log`, hasilnya `false`, penanda tidak ditulis.
    Provider `notificationPermissionServiceProvider` di `providers.dart`.
  - `subscription_form_view_model.dart`: `save` memanggil `requestPermissionOnce()` setelah
    validasi dan `isSaving = true`, sebelum `add`/`update`, bila langganan punya pengingat
    (`status == trial || reminderDaysBefore != null`). Penolakan tidak menghentikan simpan.
    Berlaku juga di mode ubah.
  - `settings_view_model.dart`: tombol debug "Kirim notifikasi uji" ikut memakai
    `requestPermissionOnce()` (disetujui), supaya tombol itu tidak menjawab dialog tanpa
    menulis penanda.
  - Test: `notification_permission_service_test.dart` baru (memakai
    `SharedPreferences.setMockInitialValues`); `fake_notification_permission_service.dart` baru;
    grup "izin notifikasi (BR-07)" di `subscription_form_view_model_test.dart`;
    `settings_view_model_test.dart` memeriksa panggilan lewat fake baru (harapan
    `notifications.permissionRequests` diganti; perubahan perilaku yang disengaja);
    `settings_screen_test.dart` memakai `setMockInitialValues`;
    `subscription_form_screen_test.dart` grup repository palsu meng-override provider izin
    (tanpa itu plugin asli dibuat dan `pumpAndSettle` timeout).
  - `docs/architecture.md`: bagian 2 (file baru, `utils/` urut abjad, tambah
    `thousands_separator_input_formatter.dart`) dan bagian 6 langkah 1.
- Temuan terverifikasi (uji 6.2a di iOS Simulator oleh pengguna): **sebelum izin diberikan,
  tidak ada entri** di "Lihat notifikasi terjadwal". Setelah Allow dan langganan disimpan
  ulang, entrinya muncul. Jadi di iOS, jadwal yang dibuat saat izin belum ada hilang, tidak
  ditunda. Karena itu izin diminta *sebelum* `add`/`update`.
- Keputusan penting dan alasannya: penanda tidak ditulis kalau izin sudah diberikan (dialog
  tidak pernah tampil); `ReminderPlanner.planFor` tidak dipakai untuk mengecek "punya
  pengingat" karena langganan baru belum punya `id`.
- Catatan untuk sesi berikutnya:
  - **Wajib di 6.3:** langganan yang disimpan saat izin belum ada (ditolak, atau dialog belum
    pernah tampil) tidak punya jadwal di iOS. Saat aplikasi dibuka, semua pengingat harus
    dijadwalkan ulang (`planAll`, batas 64, BR-11), supaya pengguna yang menyalakan izin
    belakangan lewat Settings tetap mendapat pengingat.
  - Untuk mengulang uji BR-07 dari awal: hapus aplikasi dari simulator/HP (izin iOS dan
    penanda shared_preferences ikut terhapus).
- Uji manual (iOS Simulator, oleh pengguna, 2026-11-17): skenario A, B, dan C BR-07 lulus.
  Setelah dialog izin dijawab, form tertutup normal dan data tersimpan sesuai isian.

### 2026-11-17 — Tugas 6.2a: Jadwalkan dan batalkan pengingat saat data berubah
- Yang dibuat/diubah:
  - `lib/data/repositories/scheduling_subscription_repository.dart`: pembungkus
    `SubscriptionRepository`. `add`/`update` menyimpan lewat repository dalam, lalu membatalkan
    ketiga slot (`id×10+0..2`) dan menjadwalkan hasil `ReminderPlanner.planFor`; `delete`
    menghapus lalu membatalkan ketiga slot (BR-05, BR-10). `clock` bisa diganti di test.
  - `lib/data/services/reminder_messages.dart`: `reminderMessage(subscription, reminder)`.
    Tagihan: "Tagihan Netflix 3 hari lagi" / "besok", "Rp54.990 akan ditagih pada 12 Des 2026.".
    Trial H-2: "Trial Netflix berakhir 2 hari lagi", "Mulai 14 Des 2026 ditagih Rp54.990 /
    bulan. Batalkan sebelum itu bila tidak ingin lanjut.". Trial H-0: "Trial Netflix berakhir
    hari ini", "Batalkan hari ini bila tidak ingin ditagih Rp54.990 / bulan.".
  - `lib/data/providers.dart`: `subscriptionRepositoryProvider` = pembungkus di atas
    `LocalSubscriptionRepository` + `notificationServiceProvider`.
  - `display_labels.dart` dipindah dari `lib/ui/core/` ke `lib/utils/` (5 import UI
    diperbarui), supaya lapisan data bisa memakai label siklus ("/ bulan") tanpa meng-import UI.
  - Alat uji (permintaan pengguna, untuk iOS Simulator tanpa adb): method
    `pendingNotifications()` di `NotificationService` (+ implementasi plugin dan fake), tombol
    debug "Lihat notifikasi terjadwal" di Pengaturan (`kDebugMode`) yang membuka
    `pending_notifications_dialog.dart` berisi ID, judul, isi. Plugin tidak memberi waktu jadwal.
  - Penanda "Tugas 6.2" di `LocalSubscriptionRepository` dihapus; komentar di form/detail
    ViewModel diperbarui. Kode ViewModel tidak berubah.
  - Test baru: `scheduling_subscription_repository_test.dart`, `reminder_messages_test.dart`.
    `providers_test.dart`: harapan tipe provider diganti ke `SchedulingSubscriptionRepository`
    (perubahan perilaku yang disengaja) + test simpan lewat provider menjadwalkan. Override
    `notificationServiceProvider` dengan `FakeNotificationService` di test yang memakai database
    asli (smoke, app_shell, form/detail screen), supaya plugin asli tidak dibuat.
- Keputusan penting dan alasannya (disetujui):
  - **Pemicu di repository pembungkus**, bukan ViewModel atau `LocalSubscriptionRepository`:
    semua jalur tulis (form, hapus, batal trial, rutinitas harian 5.3) tertangani sekali; Drift
    tetap bebas plugin; tahap 2 cukup membungkus repository baru.
  - Tugas 6.2 dibagi: 6.2a (ini) dan 6.2b (izin sekali).
  - Hanya `Exception` (plugin) dan `ArgumentError` (data ditolak planner) yang ditangkap dan
    dicatat; error lain tetap dilempar. Slot dibatalkan **sebelum** `planFor`, supaya data rusak
    tidak meninggalkan jadwal lama.
  - Teks trial memakai harga setelah trial + label siklus seperti kartu daftar.
- Catatan untuk sesi berikutnya:
  - 6.2b: panggil `requestPermissionOnce()` di form ViewModel **sebelum** `add`/`update`, agar
    di iOS penjadwalan terjadi setelah izin dijawab. Penolakan tidak menghentikan simpan.
  - 6.3: rutinitas harian sudah menjadwalkan ulang langganan yang *berubah* (lewat `update`);
    6.3 tetap perlu `planAll` untuk semua langganan dan batas 64 (BR-11), karena penjadwalan
    per simpan tidak memotong ke 64.
  - Teks notifikasi butuh `initializeDateFormatting('id_ID')` (sudah di `main.dart`); test yang
    menyimpan lewat repository asli juga perlu memanggilnya.

### 2026-11-17 — Tugas 6.1: NotificationService
- Yang dibuat/diubah:
  - `pubspec.yaml`: flutter_local_notifications ^23.0.2, timezone ^0.11.2, flutter_timezone ^5.1.1.
  - `lib/data/services/notification_service.dart`: interface `NotificationService`
    (`requestPermission`, `areNotificationsEnabled`, `scheduleReminder`, `scheduleTest`,
    `cancel`, `cancelAll`); ID cadangan uji = 1 (ID pengingat selalu ≥ 10).
  - `lib/data/services/local_notification_service.dart`: implementasi plugin dengan init malas
    sekali jalan (zona waktu + plugin, tanpa minta izin); fungsi murni `reminderDateTime`,
    `scheduleModeFor`, `resolveLocation`. Provider `notificationServiceProvider` di `providers.dart`.
  - `lib/ui/settings/view_models/settings_view_model.dart` + `settings_screen.dart`: tombol
    "Kirim notifikasi uji" (1 menit lagi), hanya tampil bila `kDebugMode`.
  - Android: `build.gradle.kts` (compileSdk 37, core library desugaring), manifest
    (`RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`, dua receiver plugin),
    `res/drawable/ic_notification.xml`, `res/raw/keep.xml`. iOS: `AppDelegate.swift`
    (delegate `UNUserNotificationCenter`).
  - Test: `test/data/services/local_notification_service_test.dart`,
    `test/ui/settings/settings_view_model_test.dart`, `settings_screen_test.dart`;
    `test/fakes/fake_notification_service.dart` untuk 6.2/6.3.
- Keputusan penting dan alasannya (semua disetujui):
  - Plugin v23 mewajibkan compileSdk 37 (bawaan Flutter 36); SDK 37 diunduh otomatis oleh
    Gradle. AGP 9.1.0 tetap; build berhasil tanpa naik ke 9.1.1.
  - Exact alarm: hanya dicek (`canScheduleExactNotifications`), tidak diminta. Fallback
    `inexactAllowWhileIdle`. `USE_EXACT_ALARM` tidak dipakai (dibatasi Play Store).
    Tombol minta izin exact dicatat sebagai pilihan di roadmap 6.4.
  - Zona tidak dikenal → zona offset tetap dari perangkat (bukan UTC), hanya
    `LocationNotFoundException` yang ditangkap.
  - `scheduleReminder` selalu membatalkan ID lama dulu (BR-05) dan mengembalikan `false` bila
    waktunya sudah lewat (plugin melempar error untuk waktu lampau).
- Catatan untuk sesi berikutnya:
  - 6.2: teks notifikasi (nama + nominal) dirakit di luar service; `PlannedReminder` belum
    membawa nama.
  - 6.2: **penanda izin disetujui** (BR-07). Buat `requestPermissionOnce()` di lapisan data
    dengan penanda di shared_preferences: dialog hanya sekali di semua platform (Android 13+
    bisa menampilkannya lagi setelah penolakan pertama); penanda ditulis setelah dialog dijawab;
    tidak bertanya bila izin sudah diberikan; ViewModel hanya memanggil method ini.
  - `FakeNotificationService.scheduleReminder` tidak mengecek waktu lampau.
  - Saat jam/zona perangkat diganti saat aplikasi berjalan, `tz.local` tidak diperbarui
    sampai aplikasi dibuka ulang.

### 2026-11-17 — Tugas 5.3: Konversi trial saat aplikasi dibuka
- Yang dibuat/diubah:
  - `lib/data/services/subscription_maintenance_service.dart`: `run(today:)` membaca semua
    langganan sekali (`watchAll().first`), menjalankan `convertIfEnded` lalu `rollForward`, dan
    hanya memanggil `update` bila hasilnya `!=` aslinya. Mengembalikan `({updated, skipped})`.
    Provider `subscriptionMaintenanceServiceProvider` di `lib/data/providers.dart`.
  - `lib/ui/core/daily_maintenance_provider.dart`: `dailyMaintenanceProvider` (keepAlive)
    me-`watch` `todayProvider` lalu menjalankan rutinitas.
  - `lib/app.dart`: `SubscriptionTrackerApp` kini `ConsumerStatefulWidget`; menyalakan
    `dailyMaintenanceProvider` lewat `listenManual` (error seluruh rutinitas dicatat dengan
    `log`), dan `AppLifecycleListener(onResume:)` meng-invalidate `todayProvider`.
  - `subscription_form_view_model.dart`: `build` memakai `ref.read(todayProvider)`, bukan
    `watch`.
  - Test baru: `test/data/services/subscription_maintenance_service_test.dart`,
    `test/ui/core/daily_maintenance_provider_test.dart`; test "isian tidak hilang saat
    todayProvider berganti" di test ViewModel dan widget form. Override `todayProvider` di
    kedua test form menjadi `overrideWith((ref) => today)` agar harinya bisa diganti.
- Keputusan penting dan alasannya:
  - **Roll-forward ACTIVE (BR-03) ikut dikerjakan** (disetujui), karena satu loop dengan
    konversi; 6.3 cukup menambah jadwal ulang pengingat ke service yang sama.
  - **Pemicu saat resume dikerjakan sekarang** (disetujui). Invalidate `todayProvider` di hari
    yang sama tidak memicu apa pun karena Riverpod hanya memberi tahu pendengar bila nilai baru
    `!=` nilai lama (diuji). Ini menyelesaikan keterbatasan tengah malam dari tugas 3.1 untuk
    kasus aplikasi masuk latar belakang. Sisa batasan: aplikasi yang terus tampil di layar
    melewati tengah malam baru diperbarui pada resume berikutnya.
  - **Form membaca `todayProvider` sekali saat dibuka** (permintaan pengguna): dengan `watch`,
    resume di hari berbeda membangun ulang form dan isiannya hilang. Kedua test baru terbukti
    gagal dengan `watch`. `statusChangedAt` saat menyimpan tetap `ref.read` terbaru.
  - Data rusak: hanya `ArgumentError` yang ditangkap, per langganan, lalu dicatat dengan `log`
    dan dilewati (catatan 1.3). Kegagalan membaca database tidak ditangkap; masuk ke
    `AsyncError` provider, jadi aplikasi tidak crash.
  - Rutinitas tidak menahan tampilan pertama; hasilnya muncul lewat stream `watchAll`.
- Catatan untuk sesi berikutnya:
  - 6.3: di `SubscriptionMaintenanceService.run`, setelah loop, jadwalkan ulang semua pengingat
    lewat `ReminderPlanner.planAll` + `NotificationService`.
  - Test ViewModel `AsyncNotifier`: saat dibangun ulang, `requireValue` masih mengembalikan
    nilai lama; tunggu `.future` sebelum membandingkan.

### 2026-11-17 — Tugas 5.2c: Langganan tidak aktif hanya bisa dilihat dan dihapus
- Yang dibuat/diubah:
  - `lib/domain/models/subscription_status.dart`: getter `isInactive` (PAUSED, CANCELLED,
    EXPIRED) + test baru `test/domain/models/subscription_status_test.dart`.
    `SubscriptionListItem.isInactive` dan `SubscriptionListFilter.includes` kini memakainya,
    jadi definisi "tidak aktif" hanya ada di satu tempat.
  - `subscription_detail_view_model.dart`: `SubscriptionDetail.canEdit`; layar detail hanya
    menampilkan tombol Ubah bila `canEdit`. Hapus tetap ada.
  - `subscription_form_view_model.dart`: `SubscriptionFormState.isInactiveLocked`; `save`
    melempar `StateError('Langganan tidak aktif tidak bisa diubah')`. Layar form menampilkan
    pesan itu tanpa kolom form (pola `isTrialLocked` dari 3.3b).
  - `docs/requirements.md` bagian 6 (US-06): aturan dan keterangan bahwa perubahan data
    langganan tidak aktif hanya lewat alur aktifkan kembali (rilis 2).
  - Test: 1 domain, 1 ViewModel detail, 2 ViewModel form, 1 widget detail, 1 widget form;
    test alur penuh 5.2 diberi pengecekan tambahan (Ubah hilang setelah trial dibatalkan).
- Keputusan penting dan alasannya (semua disetujui):
  - Temuan uji manual: PAUSED/CANCELLED/EXPIRED masih bisa diubah lewat tombol Ubah.
  - Refactor dua penggolongan lama ke `isInactive`; 361 test lama lulus tanpa diubah isinya
    sebelum test baru ditambahkan.
- Catatan untuk sesi berikutnya:
  - R2.3: alur "Aktifkan kembali" menjadi satu-satunya jalan mengubah langganan tidak aktif;
    pengaman `isInactiveLocked` perlu dibuka khusus untuk alur itu.

### 2026-11-17 — Tugas 5.2b: Pilihan "Aktif | Tidak aktif" di layar Langganan
- Yang dibuat/diubah:
  - Baru `lib/ui/core/widgets/adaptive_segmented_control.dart` (`AdaptiveSegmentedControl<T>`:
    `CupertinoSlidingSegmentedControl` di iOS/macOS, `SegmentedButton` Material 3 di lainnya).
  - `subscription_list_view_model.dart`: enum `SubscriptionListFilter`, state
    `SubscriptionListState` (filter + kartu tersaring), `setFilter`;
    `SubscriptionListItem.statusChangedLabel` ("Sejak 17 Nov 2026") untuk PAUSED, CANCELLED,
    EXPIRED.
  - `subscription_list_screen.dart`: pilihan di `AppBar.bottom`, tampilan kosong per pilihan;
    `subscription_card.dart` menampilkan tanggal perubahan status di baris sisa hari.
  - `AGENTS.md`: segmented control masuk daftar komponen adaptif. `docs/requirements.md`
    bagian 6: teks US-06 AC2 dan pelengkap "Aktifkan kembali"; `docs/roadmap.md` R2.3 diberi
    sub-poin aktifkan kembali.
  - Test: 6 test ViewModel + label per status, 5 widget test baru.
- Keputusan penting dan alasannya (semua disetujui):
  - **Mencicil US-06 AC2** ("Jika ada langganan yang dijeda atau dibatalkan, ketika saya
    membuka filter Tidak Aktif, maka aplikasi menampilkan langganan tersebut beserta tanggal
    perubahan statusnya"). Saat R2.3 (US-06) dikerjakan, pilihan "Tidak aktif" dan
    `statusChangedLabel` ini dipakai ulang; tinggal menambah aksi jeda/batalkan/aktifkan kembali.
  - Penyaringan di ViewModel: `setFilter` menyaring ulang kiriman `watchAll` terakhir tanpa
    berlangganan ulang. "Aktif" mengikuti urutan repository; "Tidak aktif" diurutkan
    `statusChangedAt` terbaru, lalu `id`.
  - Pilihan nonaktif selama loading/error; pilihan tetap saat pindah tab NavigationBar
    (`indexedStack`), kembali ke "Aktif" saat aplikasi dibuka ulang.
- Catatan untuk sesi berikutnya:
  - Test lama yang disesuaikan (isi pengecekan tetap): teks kosong daftar menjadi
    "Belum ada langganan aktif" (test daftar dan alur hapus di test detail); test label
    PAUSED/CANCELLED kini pindah ke "Tidak aktif" dulu; test ViewModel membaca `.items`.
  - Layar detail belum menampilkan tanggal perubahan status; bisa ditambah di R2.3.

### 2026-11-17 — Tugas 5.2: Label "X hari lagi" dan tombol batal trial (US-12)
- Yang dibuat/diubah:
  - Label "X hari lagi" untuk trial **sudah ada** di kartu daftar (3.1), baris "Trial berakhir"
    di detail (3.3), dan kartu "Trial terdekat" di dashboard (4.2), semuanya lewat
    `formatRemainingDays` (BR-12). Yang ditambah hanya widget test label di layar detail.
  - `subscription_detail_view_model.dart`: `SubscriptionDetail.canCancelTrial` (hanya TRIAL),
    `isCancellingTrial`, dan method `cancelTrial()` yang memakai `TrialResolver.cancel` dengan
    `statusChangedAt` dari `todayProvider` (BR-06, BR-09).
  - Baru `cancel_trial_dialog.dart` (`AlertDialog.adaptive`); baru
    `lib/ui/core/widgets/adaptive_dialog_action.dart` (`AdaptiveDialogAction`, dipindah dari
    `_DialogAction` di layar detail, kini dipakai dialog hapus dan dialog trial).
  - `subscription_detail_screen.dart`: `OutlinedButton` "Saya sudah membatalkan trial ini" di
    bagian bawah (`bottomNavigationBar` + `SafeArea`), konfirmasi lalu SnackBar.
  - Test: 8 test ViewModel, 6 widget test, 1 test alur penuh (dashboard → detail trial →
    batalkan → status Dibatalkan, trial hilang dari dashboard, database in-memory).
- Keputusan penting dan alasannya (semua disetujui):
  - Tombol di bawah layar supaya selalu terlihat; setelah berhasil tetap di detail supaya
    perubahan status langsung terlihat.
  - Idempoten: bila langganan sudah CANCELLED, `TrialResolver.cancel` mengembalikan objek yang
    sama dan ViewModel tidak memanggil `update` (`statusChangedAt` tidak bergeser). Ketukan
    kedua selama menyimpan ditolak oleh flag `_isCancellingTrial`.
  - Status selain TRIAL/CANCELLED dicek di ViewModel sebelum memanggil `TrialResolver.cancel`,
    supaya `ArgumentError`-nya tidak perlu ditangkap.
- Catatan untuk sesi berikutnya:
  - 6.2: batalkan pengingat trial di `cancelTrial` (komentar `Tugas 6.2` sudah ada).
  - Test alur penuh tidak bisa memakai `tester.pageBack()`: tooltip tombol kembali berbahasa
    Indonesia ("Kembali"), jadi pakai `find.byType(BackButton)`.
  - Tombol Hapus tidak dinonaktifkan selama pembatalan trial disimpan (penyimpanan lokal
    sangat singkat); bisa ditambahkan bila perlu.

### 2026-11-17 — Tugas 5.1: Toggle "Free trial" di form (US-12)
- Yang dibuat/diubah: dua commit di branch `feat/5.1-free-trial-form`.
  - 5.1a: `subscription_form_view_model.dart` — `SubscriptionFormState` diberi `isTrial`,
    `trialStartDate`, `trialEndDate`, getter rentang (`first/lastTrialStartDate`,
    `first/lastTrialEndDate`) dan `isTrialPeriodValid`; method `setTrial`,
    `setTrialStartDate`, `setTrialEndDate`; `_trialSubscription` untuk tambah dan ubah TRIAL;
    `docs/requirements.md` BR-06 mencatat rentang tanggal dan keputusan di bawah.
  - 5.1b: baru `trial_period_fields.dart` (`TrialPeriodFields`, `TrialReminderNote`);
    `subscription_form_screen.dart` — `SwitchListTile.adaptive` "Free trial", label
    "Harga setelah trial", kolom tanggal tagihan dan dropdown pengingat disembunyikan untuk
    trial; tombol Ubah di detail tampil untuk TRIAL; `isTrialLocked` dan pesan "Langganan
    trial belum bisa diubah" dihapus.
  - Test: 14 test ViewModel trial, 4 widget test form, 1 test alur penuh (tambah TRIAL →
    detail → Ubah → simpan, database in-memory).
- Keputusan penting dan alasannya (semua disetujui):
  - Simpan TRIAL: `priceIdr` = `priceAfterTrialIdr` (keputusan 2.2); `nextPaymentDate` =
    `trialEndDate` dan anchor dari `anchorOf(trialEndDate, siklus)`, supaya konversi 5.3 dan
    roll-forward mulai dari tanggal itu. BR-13 tidak berlaku untuk TRIAL.
  - Rentang: mulai hari ini − 1 tahun s.d. hari ini (bawaan hari ini); berakhir hari ini s.d.
    hari ini + 1 tahun (dipotong ke akhir bulan, 29 Feb → 28 Feb). Mode ubah diperlebar oleh
    tanggal lama (pola 3.3c). Hari ini − 1 tahun dihitung di state form, bukan di
    `lib/domain/logic/`, karena rencana tidak menyentuh domain.
  - Toggle terkunci di mode ubah: ACTIVE ↔ TRIAL tidak diganti lewat form (itu 5.2, 5.3, R2.3).
  - Pengingat trial H-2/H-0 dijelaskan dengan teks (keputusan 1.4); `reminderDaysBefore`
    tetap disimpan (bawaan 3) untuk pengingat tagihan setelah konversi.
  - US-12 AC5: di mode tambah date picker sudah mencegah tanggal berakhir < tanggal mulai;
    pesan "Tanggal berakhir tidak boleh sebelum tanggal mulai" tetap ada dan muncul di mode
    ubah bila tanggal lama bertentangan. ViewModel juga menolaknya lewat
    `TrialResolver.isValidTrialPeriod`.
  - Test lama yang diganti karena perilakunya sengaja dibuka: "TRIAL terkunci dan tidak bisa
    disimpan" (dihapus; diganti grup free trial), "TRIAL: pesan belum bisa diubah tanpa form"
    (jadi "kolom trial terisi dan toggle terkunci"), "tombol Ubah tidak ada untuk TRIAL…"
    (bagian TRIAL dibalik, bagian id tidak ditemukan tetap).
  - Simpan sukses di widget test memakai alur penuh dengan router asli, karena `pumpForm`
    tidak punya GoRouter untuk `context.pop()` (sama dengan test simpan lama).
- Catatan untuk sesi berikutnya:
  - 5.2: label "X hari lagi" untuk trial sudah ada di kartu (3.1); tinggal detail dan tombol
    batal trial (`TrialResolver.cancel`).
  - `subscription_form_screen.dart` kini 303 baris; `_buildForm` bisa dipecah bila bertambah.

### 2026-11-17 — Roadmap: US-08 diprioritaskan di rilis 2
- Yang dibuat/diubah: `docs/roadmap.md` bagian Rilis 2 — US-08 (tagihan 30 hari ke depan)
  dipindah ke urutan pertama; nomor jadi R2.1 US-08, R2.2 US-03, R2.3 US-06, R2.4 US-09,
  R2.5 US-14/US-15.
- Keputusan penting dan alasannya: US-08 dikerjakan pertama setelah MVP karena biayanya rendah
  (`BillingDateCalculator` sudah ada) dan kartunya akan ditempatkan paling atas di dashboard.

### 2026-11-17 — Perbaikan: susun ulang kartu total dashboard
- Yang dibuat/diubah: `dashboard_totals_card.dart` — angka utama "Rata-rata per bulan" (besar),
  di bawahnya "setara <total tahunan> per tahun" dan "Dari langganan yang aktif saat ini";
  `dashboard_screen_test.dart` disesuaikan dengan teks baru (isi pengecekan TC-08 dan Rp0 tetap).
- Keputusan penting dan alasannya: total bulanan adalah hasil bagi total tahunan ÷ 12 (BR-01),
  jadi disebut "rata-rata"; total tahunan menjadi keterangan.
- Catatan untuk sesi berikutnya:
  - **US-08 (rilis 2):** kartu "Akan ditagih 30 hari ke depan" ditempatkan **paling atas** di
    dashboard, di atas kartu total.

### 2026-11-17 — Tugas 4.2: Ringkasan dashboard (jumlah aktif, trial terdekat)
- Yang dibuat/diubah: `dashboard_view_model.dart` (`NearestTrial` baru; `DashboardSummary`
  diberi `activeCount`, `nearestTrial`, dan parameter `today`; ViewModel membaca
  `todayProvider`), `dashboard_screen.dart` (`_SummarySection`: kartu "Langganan aktif" dan
  "Trial terdekat"), baru `nearest_trial_card.dart` (ketuk → detail). Test: 10 unit test
  ringkasan + 1 test ViewModel `todayProvider`, 4 widget test baru; test 4.1 disesuaikan ke
  parameter `today` (isi pengecekan tetap).
- Keputusan penting dan alasannya:
  - `activeCount` hanya ACTIVE (BR-02). Trial dikenali dari status TRIAL, bukan field trial
    (ACTIVE hasil konversi tetap menyimpan field trial, BR-06).
  - Trial terdekat = `trialEndDate` paling awal; tanggal sama → id terkecil (keputusan C).
    Trial yang tanggalnya sudah lewat tetapi masih TRIAL tetap dipilih, dengan label
    "Lewat X hari" (keputusan B), supaya tidak hilang diam-diam sebelum konversi 5.3.
  - **Berbeda dengan daftar (3.1):** TRIAL tanpa `trialEndDate` *dilewati*, tidak membuat
    dashboard error; total dan ringkasan lain tetap tampil (disetujui). TRIAL tanpa
    `priceAfterTrialIdr` tetap tampil tanpa baris "Lalu …" (tambahan kecil, alasan sama).
  - Pemilihan trial memakai record `(Subscription, DateTime)` supaya tidak perlu `!`.
- Catatan untuk sesi berikutnya:
  - Keterbatasan tengah malam dari 3.1 juga berlaku di dashboard (label "X hari lagi").
  - Setelah 5.3, trial yang lewat sudah dikonversi saat aplikasi dibuka, jadi label "Lewat"
    di dashboard praktis hanya muncul bila konversi gagal.

### 2026-11-17 — Tugas 4.1: DashboardViewModel, total bulanan dan tahunan (US-07)
- Yang dibuat/diubah: `lib/ui/dashboard/view_models/dashboard_view_model.dart` (+ `.g.dart`:
  `DashboardSummary`, `DashboardViewModel`), `lib/ui/dashboard/widgets/dashboard_screen.dart`
  (`ConsumerWidget`, loading/error/data), baru `dashboard_totals_card.dart`;
  `test/smoke_test.dart` diberi override `appDatabaseProvider` (database in-memory, seperti
  `app_shell_test.dart`). Test baru: `test/ui/dashboard/dashboard_view_model_test.dart` (7) dan
  `dashboard_screen_test.dart` (7). `docs/architecture.md` bagian 2 diperbarui.
- Keputusan penting dan alasannya:
  - 4.1 dan 4.2 dikerjakan dalam satu sesi dengan dua commit (disetujui), karena memakai
    ViewModel dan state yang sama.
  - `DashboardViewModel` = `StreamNotifier` dari `watchAll()` yang di-map ke
    `DashboardSummary.from`; total dari `CostCalculator.totals` (BR-01, BR-02 tidak ditulis
    ulang). Total ikut berubah saat data berubah (US-07 AC3).
  - Keadaan kosong (keputusan A): kartu total tetap tampil `Rp0`, ditambah ajakan "Belum ada
    langganan" dengan tombol "Tambah langganan" → `/subscriptions/new`. Bila ada langganan tetapi
    tidak ada ACTIVE, hanya `Rp0` tanpa ajakan (US-07 AC4).
  - Setelah "Coba lagi", Riverpod 3 tetap menampilkan error lama sampai data baru tiba (bukan
    spinner), karena `when` memakai `skipLoadingOnRefresh` bawaan; perilaku sama dengan daftar.
- Catatan untuk sesi berikutnya:
  - Belum dibuat (rilis 2): grafik per kategori (fl_chart) dan daftar tagihan 30 hari. Banner
    izin notifikasi di tugas 6.4.

### 2026-11-17 — Tugas 3.4: Widget test form
- Yang dibuat/diubah: tidak ada kode atau test baru; hanya `docs/roadmap.md` (3.4 dicentang) dan
  catatan ini. Kedua kriteria sudah dipenuhi test dari 3.2 dan 3.2b:
  - Field kosong ditandai (US-02 AC1): "field kosong ditandai saat Simpan" di
    `test/ui/subscriptions/subscription_form_screen_test.dart` (pesan nama, biaya, tanggal;
    `repo.added` kosong).
  - Nominal tidak valid ditolak (US-02 AC3, BR-08): "biaya tidak valid ditolak" (0 → "Minimal
    Rp1") dan "biaya sangat panjang ditolak dengan pesan maksimal" di file yang sama.
  - Pendukung di tingkat unit: "input tidak valid ditolak dan tidak disimpan" dan
    "validateSubscriptionName" di `subscription_form_view_model_test.dart`; group `validateIdr`
    di `test/utils/currency_format_test.dart` (batas 1 dan 100.000.000, format salah).
- Keputusan penting dan alasannya:
  - Siklus tidak bisa kosong (dropdown punya bawaan bulanan), jadi bagian AC1 itu tidak diuji.
  - Pesan "Masukkan angka bulat …" tidak bisa muncul di layar karena
    `ThousandsSeparatorInputFormatter` membuang karakter non-digit; diuji di tingkat unit.
  - Tidak ditambahkan (disetujui): widget test batas tepat 100.000.001 dan kolom dikosongkan di
    mode ubah, karena validatornya sama dengan yang sudah diuji.

### 2026-11-17 — Tugas 3.3c: Tanggal tagihan konsisten dengan siklus (BR-13)
- Yang dibuat/diubah: `docs/requirements.md` (BR-13 baru; tabel tahap 1 jadi BR-01 s.d.
  BR-13); `BillingDateCalculator.nextPaymentDateRange(from, period)` (memakai `nextCycle`, jadi
  pemotongan akhir bulan sama dengan BR-03); `SubscriptionFormState` diberi `today`,
  `paymentDateNeedsRepick`, `isPaymentDateAllowed`, dan `lastPaymentDate` kini getter per
  siklus (batas 5 tahun dari 3.3b dihapus); `setBillingPeriod` mengosongkan tanggal yang keluar
  rentang; `setNextPaymentDate` melempar `ArgumentError` di luar rentang; `_PaymentDateField`
  menampilkan pesan pilih ulang dan teks bantuan "Paling lambat <tanggal>. Bisa dilihat …".
  Test: 4 unit test BR-13, 6 test ViewModel, 1 widget test alur ganti siklus.
- Keputusan penting dan alasannya:
  - Mode ubah (keputusan A): tanggal lama yang lebih jauh dari hari ini + 1 siklus tetap boleh
    selama siklus sama dengan aslinya, supaya mengubah nama saja tidak memaksa memilih ulang.
    Begitu siklus diganti, BR-13 berlaku normal.
  - Teks bantuan digabung dengan teks lama (disetujui). Selama pesan error tampil, teks bantuan
    tertutup (perilaku bawaan `InputDecorator`), jadi batasnya digabung ke pesan: "Siklus
    diganti. Pilih ulang tanggal, paling lambat <tanggal>." (disetujui).
  - Test lama yang disesuaikan, isi pengecekannya tetap: harapan `lastPaymentDate` 2031 diganti
    ke batas baru; dua test mode tambah (31 Jan 2027, 29 Feb 2028) memakai `useToday` agar
    tanggal contohnya masuk rentang; test anchor id 7 memilih 15 Des 2026, bukan 15 Mar 2027;
    teks bantuan yang diharapkan mengikuti teks baru.
- Catatan untuk sesi berikutnya:
  - 5.1: pakai `BillingDateCalculator.nextPaymentDateRange` untuk batas tanggal di form trial.

### 2026-11-17 — Tugas 3.3b: Form ubah
- Yang dibuat/diubah: `SubscriptionFormViewModel` jadi family `build(int? id)` (`null` = tambah,
  angka = ubah; hasil `null` = tidak ditemukan), `SubscriptionFormState` diberi `original`,
  `isEditing`, `isTrialLocked`, `initialName`, `initialPriceText`;
  `subscription_form_screen.dart` (parameter `id`, judul "Ubah langganan", controller diisi
  lewat `ref.listenManual`, dropdown pengingat memakai `reminderLabel`);
  `subscription_detail_screen.dart` (tombol Ubah); baru `subscription_not_found_view.dart`
  (`SubscriptionNotFoundView`, dipakai detail, form ubah, dan rute edit);
  `app_router.dart` (`AppRoutes.subscriptionEdit`, rute anak `edit` di bawah `:id`);
  `currency_format.dart` (`formatIdrInput`). Test: 9 test ViewModel mode ubah, 6 widget test
  form ubah + alur penuh detail → Ubah → simpan → detail (database in-memory), 2 widget test
  tombol Ubah di detail, 1 unit test `formatIdrInput`; `FakeSubscriptionRepository` kini punya
  `stored` (untuk `getById`), `updated`, dan `updateError`.
- Keputusan penting dan alasannya:
  - TRIAL lewat deep link `/subscriptions/:id/edit`: form tidak ditampilkan, hanya pesan
    "Langganan trial belum bisa diubah"; `save` melempar `StateError` (disetujui). Dibuka
    kembali di 5.1 (tercatat di roadmap).
  - Id bukan angka di rute edit ditangani di builder rute (layar "tidak ditemukan"), karena
    `SubscriptionFormScreen(id: null)` = form tambah.
  - Batas akhir date picker di mode ubah = 5 tahun dari hari ini atau tanggal lama, mana yang
    lebih jauh (tambahan kecil di luar rencana, menjaga date picker dari tanggal di luar
    rentang).
  - Anchor (`billingDay`/`billingMonth`) hanya dihitung ulang bila tanggal atau siklus
    berubah (BR-03). Status, field trial, `isConverted`, `createdAt`, `statusChangedAt` tidak
    diubah (BR-09); `updatedAt` diisi repository.
  - Tombol Ubah dinonaktifkan selama menghapus, sama seperti tombol Hapus.
- Catatan untuk sesi berikutnya:
  - 3.4: widget test form ada di `subscription_form_screen_test.dart`. Untuk membaca isi kolom
    biaya pakai `_textOf`, bukan `find.text`, karena hint "54.990" ikut ada di pohon widget.
  - 5.1: hapus `isTrialLocked` (state, cabang di layar form, cek di `save`) dan syarat
    `status != trial` pada tombol Ubah di detail; ada penanda "Tugas 5.1" di semuanya.
  - 6.2: penanda penjadwalan ulang pengingat setelah ubah ada di
    `SubscriptionFormViewModel.save` (US-05 AC4).

### 2026-11-17 — Tugas 3.3a: Detail + hapus
- Yang dibuat/diubah: `lib/ui/subscriptions/view_models/subscription_detail_view_model.dart`
  (+ `.g.dart`: `SubscriptionDetail`, `DetailRow`, `SubscriptionDetailViewModel`),
  `lib/ui/subscriptions/widgets/subscription_detail_screen.dart`,
  `lib/routing/app_router.dart` (`AppRoutes.subscriptionDetail`, rute `:id`, navigator root),
  `subscription_card.dart` (`onTap`), `subscription_list_screen.dart` (ketuk kartu → detail),
  `lib/ui/core/display_labels.dart` (`reminderLabel`). Test:
  `subscription_detail_view_model_test.dart` (13), `subscription_detail_screen_test.dart` (9,
  termasuk alur penuh daftar → detail → hapus → daftar dengan database in-memory), 1 test baru
  di `subscription_list_screen_test.dart`; `FakeSubscriptionRepository.delete` mencatat ke
  `deletedIds` (bisa gagal lewat `deleteError`).
- Keputusan penting dan alasannya:
  - 3.3 dipecah: 3.3a (detail + hapus) dan 3.3b (form ubah) (disetujui).
  - Form tambah dan detail tampil di atas tab tanpa NavigationBar (`parentNavigatorKey` ke
    navigator root) (disetujui; menutup "belum diputuskan" di catatan 3.2).
  - Detail = `StreamNotifier` family `id` yang mengikuti `watchAll()`, bukan `getById`: layar ikut
    berubah setelah diubah dan menjadi "tidak ditemukan" setelah dihapus. Interface repository
    tidak berubah.
  - Selama menghapus, kiriman stream "sudah tidak ada" dilewati supaya layar tidak sempat
    berganti ke "tidak ditemukan" saat animasi keluar.
  - Id tidak ada, sudah dihapus, atau bukan angka: `EmptyView` "Langganan tidak ditemukan /
    Mungkin sudah dihapus.", tanpa tombol Hapus.
  - Baris detail disusun di ViewModel (`DetailRow`). Tanggal dan pengingat hanya untuk ACTIVE
    (tagihan) dan TRIAL (akhir trial, pengingat H-2 dan hari terakhir, BR-06); status lain tidak
    ditagih (BR-02).
  - Tombol dialog: `CupertinoDialogAction` (Hapus destruktif) di iOS, `TextButton` (Hapus merah)
    di Android.
  - Rute `edit` belum didaftarkan (berbeda dari rencana): isinya baru ada di 3.3b, dan
    `Placeholder` bisa terbuka lewat deep link.
  - Untuk 3.3b (disetujui):
    1. Di mode ubah, batas awal date picker = tanggal lama atau hari ini, mana yang lebih dulu.
       Alasan: roll-forward baru ada di 6.3, jadi `nextPaymentDate` bisa sudah lewat, dan date
       picker gagal bila tanggal awalnya sebelum batas awal.
    2. Tombol Ubah disembunyikan untuk TRIAL sampai tugas 5.1. Alasan: form belum punya kolom
       trial, dan mengubah biaya TRIAL membuat `priceIdr` ≠ `priceAfterTrialIdr` (BR-06).
       5.1 wajib mengaktifkannya kembali (tercatat di roadmap).
- Catatan untuk sesi berikutnya:
  - Rencana 3.3b (form ubah, US-05 AC1):
    - `SubscriptionFormViewModel.build(int? id)` jadi family: `null` = tambah, angka = ubah.
      Pemanggil di test lama berubah ke `subscriptionFormViewModelProvider(null)`; isi test
      tidak dikurangi.
    - Mode ubah memuat lewat `getById`; `null` → tampilan "Langganan tidak ditemukan" yang sama
      dengan detail. State menyimpan `original`, nama, dan teks biaya awal.
    - Controller nama dan biaya diisi sekali saat data pertama dimuat (`ref.listenManual` di
      `initState`). Teks biaya harus sudah bertitik (`54.990`) lewat `formatIdrInput` baru di
      `currency_format.dart` (+ unit test), karena formatter hanya jalan saat mengetik (3.2b).
    - Simpan: `update(original.copyWith(...))`. `billingDay`/`billingMonth` dihitung ulang dengan
      `anchorOf` hanya bila tanggal atau siklus berubah (BR-03: billingDay 31 yang sedang jatuh
      28 Feb tidak boleh jadi 28). `status`, field trial, `isConverted`, `createdAt`, dan
      `statusChangedAt` tidak diubah. Setelah berhasil, `pop()` ke detail (ikut berubah lewat
      stream).
    - Daftarkan rute anak `edit` di bawah `:id` (dengan `parentNavigatorKey`, ada komentar
      penanda), tambah `AppRoutes.subscriptionEdit`, tombol Ubah (`Icons.edit_outlined`) di
      AppBar detail (penanda ada). Judul form "Ubah langganan".
    - Fake repository: `getById` dari data test, `update` mencatat ke `updated`.
    - `reminderLabel` bisa dipakai di dropdown pengingat form.
    - Penjadwalan ulang pengingat (US-05 AC4) tetap di 6.2.
  - BR-10 (pengingat dibatalkan saat hapus) belum berlaku sampai 6.2; penanda di
    `SubscriptionDetailViewModel.delete`.
  - 5.2: penanda tombol "Saya sudah membatalkan trial ini" ada di layar detail.
  - Widget test detail dengan repository palsu memakai GoRouter kecil supaya `context.pop()`
    berhasil; perlu dua `pump()` setelah `pumpWidget` (router, lalu kategori dimuat) sebelum
    `emit`.

### 2026-11-17 — Tugas 3.2b: Perbaikan form tambah
- Yang dibuat/diubah: `lib/utils/thousands_separator_input_formatter.dart`
  (`ThousandsSeparatorInputFormatter`), dipasang di kolom biaya
  `subscription_form_screen.dart`; kolom tanggal kini berlabel "Ditagih berikutnya pada" dengan
  teks bantuan. Test: `test/utils/thousands_separator_input_formatter_test.dart` (unit),
  4 widget test baru di `subscription_form_screen_test.dart`, termasuk alur penuh (router asli +
  database in-memory) yang mengetik `400000` dan memeriksa `priceIdr` tersimpan `400000`.
- Keputusan penting dan alasannya:
  - Formatter membuang semua selain digit, jadi pesan "Masukkan angka bulat" tidak bisa muncul
    lagi dari form (disetujui). `validateIdr` dan test-nya tidak diubah.
  - Jumlah digit tidak dibatasi (disetujui); angka yang melebihi `int` tetap diberi pesan
    "Maksimal Rp100.000.000" (ada test unit dan widget).
  - Nol di depan dibuang kecuali angkanya `0` (supaya "Minimal Rp1" tetap muncul).
  - Kursor ditaruh setelah digit ke-n yang sama. Backspace tepat di belakang titik menghapus
    digit di kirinya (`400.|000` → `40|.000`).
  - Formatter di `lib/utils/`, bukan `domain/logic/`, karena meng-import `flutter/services`.
- Catatan untuk sesi berikutnya:
  - 3.3 dan 5.1: pakai formatter yang sama di kolom biaya mode ubah dan harga setelah trial.
    Saat mengisi controller mode ubah, isi dengan teks yang sudah berformat (mis. `54.990`),
    karena formatter hanya berjalan saat pengguna mengetik.
  - Widget test dengan `MaterialApp` biasa (tanpa GoRouter) tidak bisa menyimpan dengan sukses
    karena `context.pop()` butuh GoRouter; uji simpan sukses lewat test alur penuh.

### 2026-11-17 — Tugas 3.2: Form tambah langganan
- Yang dibuat/diubah: `lib/ui/subscriptions/view_models/subscription_form_view_model.dart`
  (+ `.g.dart`: `SubscriptionFormState`, `SubscriptionFormViewModel`, `validateSubscriptionName`),
  `lib/ui/subscriptions/widgets/subscription_form_screen.dart`,
  `lib/ui/core/widgets/adaptive_date_picker.dart` (`showAdaptiveDatePicker`),
  `lib/routing/app_router.dart` (`AppRoutes.subscriptionNew`, rute anak `new`),
  `subscription_list_screen.dart` (FAB → `context.push`, SnackBar sementara dihapus).
  Test: `subscription_form_view_model_test.dart` (13), `subscription_form_screen_test.dart` (9,
  termasuk alur penuh daftar → form → simpan → daftar dengan database in-memory),
  `test/fakes/fake_category_repository.dart`; `FakeSubscriptionRepository.add` kini mencatat ke
  `added` (dan bisa gagal lewat `addError`). Test FAB lama (cek SnackBar sementara) diganti
  "tombol tambah membuka form tambah". `docs/architecture.md` bagian 2 diperbarui.
- Keputusan penting dan alasannya:
  - Tanggal tagihan berikutnya: hari ini s.d. 5 tahun ke depan; picker dibuka di hari ini
    walaupun field masih kosong (disetujui). Rentang dihitung di ViewModel (`firstPaymentDate`,
    `lastPaymentDate`) supaya view tidak membaca `todayProvider`.
  - Teks nama/biaya dipegang `TextEditingController` di layar; pilihan lain (siklus, tanggal,
    kategori, pengingat) di `SubscriptionFormState`. `save(name:, priceText:)` memvalidasi
    ulang dan melempar `ArgumentError` bila form belum valid; kegagalan repository ditangkap
    `AsyncValue.guard` → `false` → SnackBar "Gagal menyimpan. Coba lagi.".
  - Pengingat (BR-04): pilihan dari `reminderOptions` (disaring `isValidReminderDays`).
    Saat siklus diganti, pilihan yang tidak valid turun ke pilihan valid terbesar yang lebih
    kecil (7 → 3 untuk mingguan); `setReminderDays` menolak nilai tidak valid. Mingguan diberi
    helper text "paling lama 3 hari sebelum".
  - Nama: wajib, di-trim, maksimal 100 karakter (sama dengan CHECK tabel).
  - Form dibuka sebagai rute anak di branch Langganan, jadi NavigationBar tetap terlihat di form.
  - ViewModel belum punya parameter (disetujui); 3.3 menjadikannya family dengan `id`.
- Catatan untuk sesi berikutnya:
  - 3.3: `SubscriptionFormViewModel` diberi parameter `int? id` (family); mode ubah memuat
    langganan, mengisi controller, dan memanggil `update`. `statusChangedAt` hanya berubah bila
    status berubah (BR-09).
  - 5.1: tambah `isTrial`, `trialStartDate`, `trialEndDate` ke `SubscriptionFormState`
    (tempat ditandai komentar), toggle di layar di bawah kolom biaya, cabang TRIAL di
    `_buildSubscription` (`priceIdr` = `priceAfterTrialIdr`, BR-06). Pakai ulang
    `showAdaptiveDatePicker`.
  - 3.4: widget test form sudah sebagian ada di `subscription_form_screen_test.dart`; tambahkan
    di file yang sama. Tap kolom tanggal lewat ikon `Icons.calendar_today_outlined` (tap pada
    label memberi peringatan hit-test). Tombol OK date picker Material berbahasa Indonesia = "OKE".
  - Widget test dengan `MaterialApp.router` + repository palsu: `pump()` sekali setelah
    `pumpWidget` sebelum `emit`, karena layar dibangun pada frame berikutnya; tanpa itu kiriman
    hilang dan `pumpAndSettle` berputar sampai timeout karena spinner loading.
  - Belum diputuskan: menyembunyikan NavigationBar di form/detail (`parentNavigatorKey` ke
    navigator root). Bisa dibahas di 3.3 atau 7.1.

### 2026-11-17 — Tugas 3.1: Daftar langganan
- Yang dibuat/diubah: `lib/ui/subscriptions/view_models/subscription_list_view_model.dart`
  (+ `.g.dart`: `SubscriptionListItem`, `SubscriptionListViewModel`),
  `lib/ui/subscriptions/widgets/subscription_list_screen.dart`, `subscription_card.dart`,
  `lib/ui/core/today_provider.dart` (+ `.g.dart`), `lib/ui/core/display_labels.dart`
  (label siklus/status), `lib/ui/core/widgets/state_views.dart` (`LoadingView`, `ErrorView`,
  `EmptyView`). Test: `test/fakes/fake_subscription_repository.dart` (repository palsu +
  `testSubscription`), `test/ui/subscriptions/subscription_list_view_model_test.dart`,
  `subscription_list_screen_test.dart`, `test/ui/core/today_provider_test.dart`;
  `test/ui/app_shell_test.dart` diberi override database. AGENTS.md: ViewModel boleh
  `StreamNotifier`. `.gitkeep` di `view_models/` dihapus.
- Keputusan penting dan alasannya:
  - (A) ViewModel = `StreamNotifier` (`build()` mengembalikan `watchAll()` yang di-map), jadi
    daftar berubah otomatis saat data berubah (disetujui; AGENTS.md diperbarui).
  - (B) TRIAL: chip "Trial" dari `status == trial`; sisa hari dihitung ke `trialEndDate`;
    harga = `priceAfterTrialIdr` + "setelah trial". TRIAL tanpa `trialEndDate`/`priceAfterTrialIdr`
    melempar `ArgumentError`, sehingga seluruh daftar tampil error (data rusak tidak disembunyikan).
  - PAUSED "Dijeda", CANCELLED "Dibatalkan", EXPIRED "Berakhir": chip tanpa hitungan hari, teks
    diredupkan lewat warna (bukan Opacity, NFR-04). ACTIVE tanpa chip: "3 hari lagi · 20 Nov 2026".
  - (C) FAB "Tambah langganan" sementara menampilkan SnackBar "Form tambah belum tersedia".
  - `todayProvider` di `lib/ui/core/` (dipakai juga oleh dashboard, detail, form trial).
    Label dihitung di ViewModel (`SubscriptionListItem.from`), kartu hanya menampilkan.
  - Urutan daftar = urutan repository (`nextPaymentDate`, `id`); belum ada filter (US-06).
- Catatan untuk sesi berikutnya:
  - **Keterbatasan tengah malam:** `todayProvider` dihitung sekali selama provider hidup. Bila
    aplikasi terbuka melewati tengah malam, label sisa hari tidak berganti sampai ViewModel
    dibangun ulang. Rencana: `ref.invalidate(todayProvider)` saat aplikasi kembali ke depan
    (lifecycle resume), bersama 6.3 atau 7.1.
  - 3.2: ganti isi `_openAddForm` di `subscription_list_screen.dart` dengan
    `context.push('/subscriptions/new')`; pakai `display_labels.dart` untuk pilihan siklus.
  - Widget test yang membuka tab Langganan lewat aplikasi penuh wajib meng-override
    `appDatabaseProvider` (lihat `app_shell_test.dart`, pakai
    `DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true)`). Tanpa itu
    database asli tidak pernah terbuka dan `pumpAndSettle` time out. `smoke_test` belum perlu
    karena hanya membuka Dashboard (branch go_router dibangun saat dibuka); **4.1 akan butuh**.
  - Widget test dengan repository palsu: pakai `ProviderScope(retry: (_, _) => null)` supaya
    retry otomatis Riverpod 3 tidak meninggalkan timer, dan `pump()` (bukan `pumpAndSettle()`)
    selama spinner loading tampil.
  - `docs/architecture.md` bagian 2 belum mencantumkan `today_provider.dart`,
    `display_labels.dart`, `state_views.dart`, dan masih menyebut ViewModel "AsyncNotifier".

### 2026-11-17 — Tugas 2.3: CategoryRepository + provider Riverpod
- Yang dibuat/diubah: `lib/data/repositories/category_repository.dart` (interface: `getAll`,
  `getById`), `lib/data/repositories/local_category_repository.dart` (implementasi Drift),
  `lib/data/providers.dart` (+ `.g.dart`: `appDatabaseProvider`, `subscriptionRepositoryProvider`,
  `categoryRepositoryProvider`, semua `keepAlive`), test `local_category_repository_test.dart`
  (4 test) dan `test/data/providers_test.dart` (3 test). `docs/architecture.md` bagian 2 diperbarui.
- Keputusan penting dan alasannya:
  - (A) Interface dan implementasi kategori di dua file, sama dengan pola langganan, karena
    tahap 2 punya `GET /categories` (disetujui).
  - (B) Semua provider di `lib/data/providers.dart`, supaya file interface tidak meng-import
    Drift dan peralihan ke tahap 2 cukup di satu file (disetujui). Provider repository
    mengembalikan tipe interface.
  - Kategori hanya dibaca di tahap 1 (kelola kategori = US-15). `getAll` urut `id` naik
    sehingga urutan seed tetap ("Lainnya" terakhir).
- Catatan untuk sesi berikutnya:
  - Test (unit/widget) yang menyentuh repository wajib meng-override
    `appDatabaseProvider.overrideWithValue(AppDatabase(NativeDatabase.memory()))`; database
    asli (`driftDatabase`) butuh plugin platform dan tidak jalan di `flutter test`.
  - `ref.onDispose(db.close)` di `appDatabaseProvider` tidak bisa dites tanpa database asli;
    tidak ada test untuk itu.
  - `subscriptionRepositoryProvider` belum memberi `clock`; ViewModel 3.x tidak perlu.

### 2026-11-17 — Tugas 2.2: SubscriptionRepository + LocalSubscriptionRepository
- Yang dibuat/diubah: `lib/data/repositories/subscription_repository.dart` (interface, hanya
  model domain), `lib/data/repositories/local_subscription_repository.dart` (implementasi Drift +
  konversi baris ↔ model), `test/data/repositories/local_subscription_repository_test.dart`
  (17 test, `NativeDatabase.memory()`). `.gitkeep` di kedua folder `repositories/` dihapus.
- Keputusan penting dan alasannya:
  - Tanggal: teks `YYYY-MM-DD` ↔ `DateTime.utc` dengan parser sendiri (bukan `DateTime.parse`,
    yang menghasilkan waktu lokal); tanggal yang tidak ada (`2026-02-30`) → `FormatException`.
    Enum sudah dikonversi oleh `textEnum` Drift.
  - Waktu sekarang disuntikkan lewat `clock` (bawaan `DateTime.now`). `createdAt`/`updatedAt`
    dipotong ke detik dan dijadikan waktu lokal sebelum disimpan, sama dengan cara Drift
    membacanya kembali (keputusan C, 2.1), sehingga model hasil `add`/`update` `==` hasil `getById`.
  - `add` mengabaikan `createdAt`/`updatedAt` dari pemanggil; `update` memakai `createdAt` lama
    dari database dan tidak menyentuh `remoteId`.
  - (A) `add` dengan `id` → `ArgumentError`; `update` dengan `id` null/tidak ada → `StateError`.
    (B) `delete` id yang tidak ada tidak melakukan apa-apa. (C) Repository tidak mengisi
    `statusChangedAt` sendiri (BR-09); disimpan apa adanya dari pemanggil (semua disetujui).
  - `watchAll` terurut `nextPaymentDate` lalu `id` naik.
- Catatan untuk sesi berikutnya:
  - **US-06 (rilis 2): buat satu fungsi domain untuk mengganti status yang sekaligus mengisi
    `statusChangedAt`**, supaya pemanggil tidak bisa lupa mengisinya (BR-09).
  - 6.2: titik penjadwalan/pembatalan notifikasi sudah ditandai komentar `Tugas 6.2` di
    `add`/`update`/`delete`.
  - **Diputuskan (BR-06): saat menyimpan TRIAL, `priceIdr` = `priceAfterTrialIdr`.** CHECK
    `price_idr` 1..100.000.000 tidak diubah; total aman karena TRIAL tidak dihitung (BR-02).
    Form trial (5.1) wajib mengisinya begitu. Test model lama memakai `priceIdr: 0`, tetapi
    tidak disimpan ke DB.
  - 2.3: provider repository cukup `LocalSubscriptionRepository(ref.watch(appDatabaseProvider))`.

### 2026-11-17 — Tugas 2.1: Tabel Drift + seed
- Yang dibuat/diubah: `lib/data/database/tables.dart` (`Categories`, `CatalogServices`,
  `Subscriptions`), `lib/data/database/seed_data.dart` (6 kategori, 25 layanan),
  `lib/data/database/app_database.dart` (+ `.g.dart`), `test/data/database/app_database_test.dart`.
  `.gitkeep` di `lib/data/database/` dihapus. Model domain tidak diubah.
- Keputusan penting dan alasannya:
  - Kelas data bernama `CategoryRow`, `CatalogServiceRow`, `SubscriptionRow`
    (`@DataClassName`) agar tidak bentrok dengan model domain.
  - `PRAGMA foreign_keys = ON` di `beforeOpen` (setiap kali dibuka). `subscriptions.categoryId`
    dan `catalogServiceId`: ON DELETE SET NULL. `catalog_services.categoryId`: RESTRICT (disetujui, A).
  - Tanggal tagihan/trial = `text()` `YYYY-MM-DD` dengan CHECK GLOB; enum = `textEnum` (`.name`,
    contoh `'active'`) dengan CHECK `IN`; uang = `integer()` dengan CHECK 1..100.000.000.
    `reminderDaysBefore` CHECK `IN (1, 3, 7)` (sama dengan `ReminderPlanner.allowedDays`), default 3.
  - Hanya CHECK per kolom; aturan antar-kolom (YEARLY ↔ `billingMonth`, TRIAL ↔ field trial) tetap
    dijaga domain (disetujui, B).
  - Index: `subscriptions(status)`, `(next_payment_date)`, `(category_id)`, `(catalog_service_id)`,
    `catalog_services(category_id)`.
  - Seed diisi sekali di `onCreate`; `cancellationUrl` dan `logoAsset` katalog masih null.
  - `tables.dart` memakai `ignore_for_file: recursive_getters`: false positive pola `.check()` Drift.
- Catatan untuk sesi berikutnya:
  - **2.2: `createdAt`/`updatedAt` disimpan Drift dalam detik (milidetik hilang)** (disetujui, C).
    Test round-trip pakai waktu tanpa milidetik, atau repository memotongnya sebelum menyimpan.
  - 2.2 mengonversi teks tanggal ↔ `DateTime.utc` (dateOnly) dan `SubscriptionRow` ↔ `Subscription`.
  - Pelanggaran CHECK/FK muncul sebagai `SqliteException`; validasi BR-08 tetap harus dilakukan di
    form sebelum menyimpan.
  - Saat skema berubah: naikkan `schemaVersion` dan tambah `onUpgrade` (belum ada).
  - 2.3: provider `AppDatabase` memakai konstruktor tanpa argumen (`driftDatabase(name: ...)`).

### 2026-11-17 — Tugas 1.6: currency_format dan date_format
- Yang dibuat/diubah: `lib/config/app_constants.dart` (`minPriceIdr = 1`,
  `maxPriceIdr = 100000000`); `lib/utils/currency_format.dart` (`formatIdr`, `parseIdr`,
  `validateIdr`); `lib/utils/date_format.dart` (`formatDate`, `daysUntil`,
  `formatRemainingDays`); `test/utils/currency_format_test.dart`,
  `test/utils/date_format_test.dart`. `.gitkeep` di `lib/config/` dan `lib/utils/` dihapus.
- Keputusan penting dan alasannya:
  - Batas nominal BR-08 di `app_constants.dart` (disetujui), sesuai architecture.md.
  - `parseIdr` **ketat** (disetujui): hanya `"54990"` atau `"54.990"` (titik tiap 3 digit),
    spasi awal/akhir di-trim. Koma, desimal, minus, awalan `Rp`, dan titik salah tempat
    menghasilkan `null`. Batas nominal tidak dicek di `parseIdr`, hanya di `validateIdr`.
  - `validateIdr` mengembalikan pesan Indonesia atau `null` (valid), jadi bisa langsung
    dipasang sebagai `validator` di `TextFormField`. Angka yang melebihi `int` dilaporkan
    "Maksimal Rp100.000.000", bukan "bukan angka".
  - Tanggal lewat diberi label "Kemarin" / "Lewat X hari" (disetujui), tidak melempar error,
    karena langganan PAUSED/CANCELLED bisa punya tanggal lama. `daysUntil` dan
    `formatRemainingDays` menolak tanggal yang bukan `dateOnly` dengan `ArgumentError`.
  - Locale `'id_ID'` ditulis eksplisit di setiap formatter, tidak bergantung pada
    `Intl.defaultLocale`.
- Catatan untuk sesi berikutnya:
  - **Tugas 3.2 (dan 5.1 untuk harga setelah trial): kolom biaya menampilkan "Rp" sebagai
    prefix tetap di dalam field** (misalnya `InputDecoration(prefixText: 'Rp')`) **dan memakai
    keyboard angka** (`keyboardType: TextInputType.number`), karena `parseIdr` menolak awalan
    "Rp". Pakai `validateIdr` sebagai `validator`, lalu `parseIdr` saat menyimpan.
  - `formatDate` butuh `initializeDateFormatting('id_ID')` (sudah di `main.dart`; di test
    panggil di `setUpAll`).
  - `NotificationService` (6.1) menyusun teks pengingat dengan `formatIdr(amountIdr)`.

### 2026-11-17 — Tugas 1.5: TrialResolver
- Yang dibuat/diubah: `lib/domain/logic/trial_resolver.dart` (`abstract final class
  TrialResolver` dengan `isValidTrialPeriod`, `convertIfEnded`, `cancel`);
  `test/domain/logic/trial_resolver_test.dart`.
- Keputusan penting dan alasannya:
  - `isValidTrialPeriod(start, end)`: hanya berakhir < mulai yang ditolak; trial 1 hari
    (mulai = berakhir) diterima (disetujui, US-12 AC5).
  - `convertIfEnded` hanya mengonversi bila hari ini **>** `trialEndDate`; tepat di hari terakhir
    belum. Konversi: ACTIVE, `priceIdr` = `priceAfterTrialIdr`, anchor dari
    `BillingDateCalculator.anchorOf(trialEndDate, period)`, `nextPaymentDate` = `trialEndDate`
    lalu `rollForward`, `isConverted` = true, `statusChangedAt` = hari ini. `updatedAt` tidak
    diubah (sama dengan `rollForward`).
  - **Field trial (`trialStartDate`, `trialEndDate`, `priceAfterTrialIdr`) tetap tersimpan
    setelah konversi** sebagai riwayat (disetujui).
  - `cancel`: TRIAL → CANCELLED + `statusChangedAt`; yang sudah CANCELLED dikembalikan apa
    adanya (idempoten, aman diketuk dua kali); ACTIVE/PAUSED/EXPIRED melempar `ArgumentError`
    (disetujui). Pembatalan notifikasi bukan tugas resolver (6.2, BR-10).
  - Data rusak melempar `ArgumentError`: TRIAL tanpa `trialEndDate`/`priceAfterTrialIdr`,
    tanggal yang bukan `dateOnly`.
- Catatan untuk sesi berikutnya:
  - **UI fase 3 dan 5: label/tanda "Trial" harus dibaca dari `status == TRIAL`, bukan dari
    `trialEndDate != null`**, karena field trial tetap tersimpan setelah konversi. Langganan
    hasil konversi dikenali dari `isConverted`.
  - Form 5.1 memakai `isValidTrialPeriod`; tombol 5.2 memakai `cancel`; 5.3/6.3 memanggil
    `convertIfEnded` sebelum `rollForward` dan menangkap `ArgumentError` per langganan.

### 2026-11-17 — Tugas 1.4: ReminderPlanner
- Yang dibuat/diubah: `lib/domain/logic/reminder_planner.dart` (enum `ReminderSlot`, kelas
  `PlannedReminder` dengan `notificationId`, `abstract final class ReminderPlanner` dengan
  `isValidReminderDays`, `planFor`, `planAll`); `test/domain/logic/reminder_planner_test.dart`.
  BR-06 di requirements.md ditambah aturan pengingat trial; architecture.md bagian 2 tidak lagi
  menyebut jam pengingat di `app_constants.dart`.
- Keputusan penting dan alasannya:
  - Pengingat trial H-2 dan H-0 **tetap dijadwalkan walaupun `reminderDaysBefore` null**
    (keputusan pengguna); `reminderDaysBefore` hanya untuk tagihan ACTIVE.
  - Konstanta `reminderHour = 9`, `allowedDays = [1, 3, 7]`, `maxScheduled = 64` ada di
    `ReminderPlanner` (disetujui). Batas 64 berlaku di semua platform (disetujui).
  - `now` = waktu lokal (`DateTime.now()`); UTC ditolak. Perbandingan memakai angka jam dinding
    saja, jadi planner tidak butuh package timezone dan test tidak bergantung zona waktu.
  - Pengingat yang waktunya ≤ `now` dibuang, tidak dipindah ke siklus berikutnya (BR-04, BR-05).
  - `planAll` urut tanggal lalu `notificationId`, lalu dipotong ke `limit` (BR-11).
  - Data rusak melempar `ArgumentError`: ACTIVE/TRIAL tanpa `id`, hari pengingat tidak valid,
    TRIAL tanpa `trialEndDate`/`priceAfterTrialIdr`, `now` UTC, `limit` negatif.
- Catatan untuk sesi berikutnya:
  - Form 3.2 memakai `ReminderPlanner.isValidReminderDays` untuk menolak mingguan + 7 hari.
  - `NotificationService` (6.1) mengubah `PlannedReminder.date` + `reminderHour` menjadi
    `TZDateTime` lokal dan menyusun teks (nama + `amountIdr` lewat currency_format 1.6).
  - 6.2/6.3: batalkan ketiga slot (`id × 10 + 0..2`) sebelum menjadwalkan ulang; tangkap
    `ArgumentError` per langganan seperti catatan 1.3.

### 2026-11-17 — Tugas 1.3: BillingDateCalculator
- Yang dibuat/diubah: `lib/domain/logic/billing_date_calculator.dart` (`abstract final class
  BillingDateCalculator` dengan `anchorOf`, `nextCycle`, `rollForward`);
  `test/domain/logic/billing_date_calculator_test.dart`.
- Keputusan penting dan alasannya:
  - `anchorOf(date, period)` mengembalikan record `({int billingDay, int? billingMonth})`;
    `billingMonth` hanya untuk YEARLY (keputusan pengguna: dipakai ulang di form tambah 3.2,
    form ubah 3.3, dan konversi trial 1.5).
  - `nextCycle` selalu memakai `billingDay` (bukan hari dari tanggal sekarang), jadi tanggal
    yang terpotong (28 Feb) kembali ke 31 Mar. `billingMonth` diabaikan untuk siklus non-tahunan.
  - `rollForward(sub, today:)` hanya memajukan ACTIVE dengan `nextPaymentDate` < hari ini;
    tagihan tepat hari ini tidak dimajukan. **`updatedAt` tidak diubah** (disetujui);
    repository yang mengisinya saat menyimpan.
  - Input yang melanggar invariant melempar **`ArgumentError`** (disetujui): billingDay di luar
    1–31, YEARLY tanpa/di luar billingMonth 1–12, atau tanggal yang bukan `dateOnly`.
- Catatan untuk sesi berikutnya:
  - **Tugas 6.3:** pemanggil `rollForward` (dan konversi trial 1.5) harus menangkap
    `ArgumentError` **per langganan**, melewati data yang rusak (sebaiknya dicatat/log), dan
    tetap memproses langganan lain supaya aplikasi tidak crash saat dibuka. Tangkap
    `ArgumentError` saja, bukan `catch` umum.
  - Konversi trial (1.5): set `nextPaymentDate = trialEndDate`, ambil anchor lewat
    `anchorOf(trialEndDate, period)`, lalu panggil `rollForward`.

### 2026-11-17 — Tugas 1.2: CostCalculator
- Yang dibuat/diubah: `lib/domain/logic/cost_calculator.dart` (`abstract final class
  CostCalculator` dengan `annualCost`, `isCounted`, `totals` yang mengembalikan record
  `({int annualIdr, int monthlyIdr})`); `test/domain/logic/cost_calculator_test.dart`.
  `.gitkeep` di `lib/domain/logic/` dan `test/domain/logic/` dihapus. Pertanyaan terbuka
  soal BR-01 dihapus dari requirements.md bagian 7 (pertanyaan login/backend kini no. 1).
- Keputusan penting dan alasannya:
  - **BR-01 diikuti apa adanya** (keputusan pengguna): total tahunan = jumlah biaya tahunan
    tiap langganan, bukan bulanan × 12 seperti AC2 US-07 di AFL 1. Total bulanan = tahunan ÷ 12
    dibulatkan 0,5 ke atas; selisih < Rp12 terhadap tahunan disengaja.
  - Pembulatan memakai `int` saja: `(annual + 6) ~/ 12`, tanpa `double`.
  - Record dan kelas static dipilih (disetujui) daripada kelas `CostTotals`/fungsi top-level.
  - TRIAL tidak dihitung walaupun `priceAfterTrialIdr` terisi (BR-02); baru masuk setelah
    dikonversi (BR-06, tugas 1.5).
- Catatan untuk sesi berikutnya: `DashboardViewModel` (4.1) cukup memanggil
  `CostCalculator.totals(list)` pada setiap emisi Stream repository.

### 2026-11-17 — Tugas 1.1: enum dan model domain
- Yang dibuat/diubah: `lib/domain/models/billing_period.dart`, `subscription_status.dart`
  (enum), `category.dart`, `subscription.dart` (immutable, `copyWith`, `==`, `hashCode`,
  `toString`); `lib/domain/date_only.dart` (`dateOnly`, `isDateOnly`); test di
  `test/domain/date_only_test.dart` dan `test/domain/models/`. `.gitkeep` di
  `lib/domain/models/` dihapus. Pertanyaan terbuka no. 1 di requirements.md dihapus.
- Keputusan penting dan alasannya:
  - **QUARTERLY dipertahankan** (disetujui) sesuai BR-01 dan architecture.md.
  - Tanggal tanpa jam di domain = `DateTime.utc(y, m, d)` (disetujui), bebas DST. Buat dengan
    `dateOnly(...)`; constructor `Subscription` meng-assert `nextPaymentDate`,
    `statusChangedAt`, `trialStartDate`, `trialEndDate` lolos `isDateOnly`. `createdAt` dan
    `updatedAt` tetap waktu biasa. Karena assert memanggil fungsi, constructor `Subscription`
    tidak bisa `const` (`Category` tetap `const`).
  - `copyWith` untuk field nullable memakai parameter fungsi `T? Function()?` (disetujui):
    `copyWith(reminderDaysBefore: () => null)` mengosongkan; salah tipe ditangkap analyzer.
  - Belum dimasukkan: `remoteId` (tahap 2), model `CatalogService` (rilis 2), validasi nilai
    (BR-08, tugas 3.2), konversi enum ↔ teks DB (tugas 2.1/2.2).
- Catatan untuk sesi berikutnya: "hari ini" di kalkulator 1.3–1.5 sebaiknya diterima sebagai
  parameter (`dateOnly(DateTime.now())` dipanggil pemanggil) agar test deterministik.
  Repository (2.2) mengubah `DateTime.utc` ↔ teks `YYYY-MM-DD`.

### 2026-11-16 — Keputusan: aturan UI adaptif
- Yang dibuat/diubah: `AGENTS.md` bagian "Aturan arsitektur" ditambah aturan UI adaptif.
- Keputusan penting dan alasannya: UI tetap Material 3 di kedua platform; hanya switch, dialog
  konfirmasi, indikator loading, dan date picker yang memakai versi adaptif agar terasa natural
  di iPhone. Komponen lain tidak dibuat terpisah per platform supaya kode tetap satu.
- Catatan untuk sesi berikutnya: Flutter tidak punya `showDatePicker` adaptif bawaan; untuk
  date picker (3.2, 5.1) perlu cek `Theme.of(context).platform` lalu pilih `showDatePicker`
  atau `CupertinoDatePicker` di dalam `showCupertinoModalPopup`. Sebaiknya dibungkus dalam satu
  helper di `lib/ui/core/widgets/`.

### 2026-11-16 — Tugas 0.4: go_router dengan 3 tab kosong
- Yang dibuat/diubah: `lib/routing/app_router.dart` (provider `appRouter` + `AppRoutes`,
  `StatefulShellRoute.indexedStack` dengan branch `/`, `/subscriptions`, `/settings`) dan
  `app_router.g.dart`; `lib/ui/core/widgets/app_shell.dart` (`NavigationBar` Material 3);
  placeholder `DashboardScreen`, `SubscriptionListScreen`, `SettingsScreen`;
  `lib/app.dart` jadi `ConsumerWidget` dengan `MaterialApp.router`;
  `test/smoke_test.dart` (dibungkus `ProviderScope`; test judul placeholder diganti cek
  `DashboardScreen`); `test/ui/app_shell_test.dart` baru. `.gitkeep` di folder yang kini
  berisi file dihapus.
- Keputusan penting dan alasannya: router sebagai provider Riverpod `keepAlive` (disetujui),
  supaya redirect login tahap 2 bisa membaca provider auth dan tiap test mendapat router baru.
  **File `*.g.dart` ikut di-commit ke Git** (disetujui): project bisa langsung dijalankan
  setelah clone tanpa build_runner; tetap jalankan build_runner setelah mengubah kode
  beranotasi dan commit hasilnya bersama sumbernya.
- Catatan untuk sesi berikutnya: sub-rute `/subscriptions/new`, `/subscriptions/:id`,
  `/subscriptions/:id/edit` ditambahkan sebagai `routes` anak di branch Langganan (3.2–3.3).
  Tap ulang tab aktif kembali ke layar awal tab itu (`initialLocation`).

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
