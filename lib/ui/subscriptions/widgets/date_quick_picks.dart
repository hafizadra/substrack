import 'package:flutter/material.dart';

import '../view_models/subscription_form_view_model.dart';

/// Baris chip pilihan cepat di bawah kolom tanggal (tugas 7.5 R2). Mengetuk
/// chip sama dengan memilih tanggalnya di date picker.
///
/// [picks] sudah disaring ViewModel; chip yang tanggalnya tidak valid tidak
/// pernah sampai ke sini. Bila kosong, tidak ada yang ditampilkan.
class DateQuickPicks extends StatelessWidget {
  const DateQuickPicks({
    super.key,
    required this.picks,
    required this.label,
    required this.onSelected,
  });

  final List<DateQuickPick> picks;

  /// Teks chip dari jumlah hari, misalnya `(days) => '$days hari lagi'`.
  final String Function(int days) label;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    if (picks.isEmpty) return const SizedBox.shrink();

    // Align: rata kiri sejajar kolom tanggal, juga di dalam Column yang
    // memusatkan anaknya (TrialPeriodFields).
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Wrap(
          spacing: 8,
          children: [
            for (final pick in picks)
              ActionChip(
                label: Text(label(pick.days)),
                onPressed: () => onSelected(pick.date),
              ),
          ],
        ),
      ),
    );
  }
}
