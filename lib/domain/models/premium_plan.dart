/// Paket SubsTrack Premium di prototipe Upgrade (tugas P.2,
/// requirements.md bagian 6). Hanya untuk tampilan model bisnis freemium:
/// tidak ada pembayaran dan tidak mengubah status akun.
enum PremiumPlan {
  monthly(label: 'Bulanan', priceIdr: 12900, period: 'bulan'),
  yearly(label: 'Tahunan', priceIdr: 99000, period: 'tahun');

  const PremiumPlan({
    required this.label,
    required this.priceIdr,
    required this.period,
  });

  /// Nama paket di pilihan harga.
  final String label;

  /// Harga contoh dalam rupiah (int, bukan double).
  final int priceIdr;

  /// Satuan waktu untuk teks "Rp… per [period]".
  final String period;
}
