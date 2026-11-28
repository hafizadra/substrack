# Brief Refinement Desain SubsTrack (hasil usability testing)

Dokumen ini berisi perubahan yang perlu diterapkan di aplikasi SubsTrack (Flutter, Material 3, Riverpod, Drift, go_router) berdasarkan hasil usability testing dengan 5 peserta. Kerjakan hanya perubahan di bawah ini. Jangan mengubah logika notifikasi, model data, skema database, navigasi, atau layar lain yang tidak disebut.

Semua teks antarmuka memakai bahasa Indonesia dan mengikuti gaya teks yang sudah ada di aplikasi.

---

## Ringkasan prioritas

| Kode | Perubahan | Prioritas | Wajib |
|---|---|---|---|
| R1 | Pindahkan sakelar Free trial ke baris paling atas form dan perjelas keterangannya | Tinggi | Ya |
| R2 | Tambah pilihan cepat tanggal dan isi otomatis tanggal mulai trial | Sedang | Ya |
| R3 | Perbesar teks keterangan di kartu total Dashboard | Rendah | Ya |
| R4 | Petunjuk satu kali di Dashboard kosong | Rendah | Opsional, kerjakan terakhir |

---

## R1. Sakelar Free trial di baris paling atas form

**Masalah dari pengujian:** kelima peserta ragu saat harus menyalakan sakelar Free trial pada tugas mencatat free trial, sehingga semuanya perlu dibantu (8 kesalahan). Sakelar saat ini berada di antara field "Nama langganan" dan "Biaya per siklus", sehingga tidak terbaca sebagai pilihan jenis langganan. Pengguna mulai mengisi nama dan biaya lebih dulu, lalu melewatkan sakelar itu.

**Perubahan:**
1. Pada form "Tambah langganan" dan form ubah langganan, pindahkan baris "Free trial" (judul, keterangan, dan sakelar) menjadi elemen pertama form, di atas field "Nama langganan".
2. Ganti teks keterangan di bawah judul "Free trial" dari "Catat trial dan harga setelah trial" menjadi:
   **"Nyalakan bila layanan ini masih dalam masa free trial"**
3. Beri baris ini latar tonal yang memisahkannya dari field di bawahnya, misalnya kontainer berwarna `surfaceContainerLow` atau `surfaceContainer` dari tema, dengan sudut membulat 12 dan padding 12 sampai 16. Gunakan warna dari `ColorScheme` tema, jangan nilai hex manual, agar mode gelap tetap benar.
4. Perilaku sakelar tidak berubah: saat dinyalakan, field berganti menjadi "Harga setelah trial", "Trial mulai", "Trial berakhir", dan seterusnya seperti sekarang.

**Kriteria selesai:**
- Saat form dibuka, baris Free trial adalah elemen pertama yang terlihat di bawah judul halaman.
- Menyalakan dan mematikan sakelar tetap mengganti field dengan benar, dan data yang sudah diketik di field nama tidak hilang.
- Tampilan benar di mode terang dan mode gelap.

---

## R2. Pilihan cepat tanggal dan tanggal mulai trial otomatis

**Masalah dari pengujian:** dua peserta menyebut pemilihan tanggal sebagai hal yang paling mengganggu. Membuka date picker untuk tanggal yang umum (misalnya 7 hari lagi) terasa merepotkan.

**Perubahan:**
1. Di bawah field tanggal berikut, tambahkan baris chip pilihan cepat (misalnya `ActionChip` atau `ChoiceChip` Material 3) di atas teks bantuan yang sudah ada:
   - **"Ditagih berikutnya pada"**: chip "7 hari lagi" dan "30 hari lagi", dihitung dari hari ini.
   - **"Trial berakhir"**: chip "7 hari", "14 hari", dan "30 hari", dihitung dari tanggal di field "Trial mulai". Label chip: "7 hari", "14 hari", "30 hari".
2. Mengetuk chip langsung mengisi field tanggal dengan tanggal hasil hitungan, sama seperti memilih dari date picker. Date picker tetap bisa dibuka seperti biasa.
3. Chip hanya ditampilkan bila tanggal hasilnya lolos validasi field yang sudah ada (batas paling awal dan paling lambat, termasuk batas untuk siklus mingguan). Chip yang hasilnya tidak valid disembunyikan, jangan ditampilkan dalam keadaan error.
4. Saat sakelar Free trial dinyalakan dan field "Trial mulai" masih kosong, isi otomatis dengan tanggal hari ini. Bila field sudah berisi, jangan diubah.

**Kriteria selesai:**
- Mengetuk "7 hari lagi" pada 27 Nov 2026 mengisi 4 Des 2026.
- Mengetuk "14 hari" dengan Trial mulai 27 Nov 2026 mengisi Trial berakhir 11 Des 2026.
- Tidak ada chip yang menghasilkan tanggal di luar batas validasi.
- Pengingat yang terjadwal tetap dihitung dari tanggal yang tersimpan, tanpa perubahan logika.

---

## R3. Teks keterangan di kartu total Dashboard

**Masalah dari pengujian:** satu peserta menilai tulisan di kartu total agak kecil.

**Perubahan:**
1. Pada kartu "Rata-rata per bulan" di Dashboard, naikkan teks "setara Rp... per tahun" satu tingkat, dari gaya body medium ke `bodyLarge` (sekitar 16).
2. Naikkan teks "Dari langganan yang aktif saat ini" dari ukuran terkecil saat ini ke `bodyMedium` (sekitar 14).
3. Angka utama dan judul kartu tidak diubah. Pastikan kartu tidak terpotong di layar kecil (lebar 360) dan pada pengaturan ukuran teks sistem yang lebih besar.

**Kriteria selesai:**
- Kedua teks terlihat lebih besar dan kartu tetap rapi tanpa overflow di lebar 360 dp dan text scale 1,3.

---

## R4 (opsional). Petunjuk satu kali di Dashboard kosong

**Masalah dari pengujian:** dua peserta agak bingung saat pertama kali menambah langganan.

**Perubahan:**
1. Saat Dashboard dalam keadaan kosong dan pengguna belum pernah menyimpan langganan, tampilkan satu baris petunjuk di atas tombol "Tambah langganan":
   **"Mulai dari sini: catat langganan pertamamu."**
2. Petunjuk hilang permanen setelah langganan pertama tersimpan. Simpan status ini di penyimpanan pengaturan yang sudah dipakai aplikasi.
3. Jangan menambah layar onboarding, overlay penuh, atau animasi berulang.

---

## Pengecekan setelah perubahan

- Kontras teks terhadap latar minimal 4,5:1 untuk teks biasa (WCAG AA), termasuk teks baru di R1, R2, dan R3, di mode terang dan gelap.
- Area sentuh chip dan sakelar minimal 48 x 48 dp.
- Jalankan `flutter analyze` tanpa error baru dan semua test yang ada tetap lulus.
- Tambahkan widget test untuk:
  - posisi baris Free trial sebagai elemen pertama form;
  - chip tanggal mengisi tanggal yang benar dan chip yang tidak valid tidak muncul;
  - Trial mulai terisi hari ini saat sakelar dinyalakan dengan field kosong.

## Hasil yang diminta setelah selesai

1. Ringkasan file yang diubah dan alasannya.
2. Tangkapan layar sebelum dan sesudah untuk: form tambah langganan (sakelar mati), form tambah langganan (sakelar nyala, bagian tanggal trial), dan Dashboard berisi.