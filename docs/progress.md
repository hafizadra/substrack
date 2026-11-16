# Progres

Diperbarui oleh agent setiap kali tugas roadmap selesai. Entri terbaru di atas.

## Status sekarang

- Fase: 0 — Fondasi
- Tugas berikutnya: 0.2
- Blocker: —

## Log

<!-- Format:
### YYYY-MM-DD — Tugas X.Y: judul
- Yang dibuat/diubah:
- Keputusan penting dan alasannya:
- Catatan untuk sesi berikutnya:
-->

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
