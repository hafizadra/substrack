import 'package:flutter/material.dart';

/// Baris "Free trial" di paling atas form (US-12 AC1, tugas 7.5 R1), dengan
/// latar tonal supaya terbaca sebagai pilihan jenis langganan, bukan field.
///
/// Mode tambah: sakelar. Mode ubah ([onChanged] `null`): hanya status, tanpa
/// sakelar mati, karena ACTIVE ↔ TRIAL tidak diganti lewat form (BR-06).
class TrialToggleRow extends StatelessWidget {
  const TrialToggleRow({
    super.key,
    required this.isTrial,
    required this.onChanged,
  });

  final bool isTrial;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final onChanged = this.onChanged;

    // Material, bukan Container berwarna: efek ketuk ListTile digambar di
    // Material terdekat, jadi akan tertutup warna Container.
    return Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: onChanged == null
          ? ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              leading: Icon(
                isTrial
                    ? Icons.hourglass_top_outlined
                    : Icons.payments_outlined,
              ),
              title: Text(isTrial ? 'Free trial' : 'Langganan berbayar'),
              subtitle: Text(
                isTrial
                    ? 'Masih dalam masa free trial. Tidak bisa diganti saat '
                          'mengubah.'
                    : 'Bukan free trial. Tidak bisa diganti saat mengubah.',
              ),
            )
          : SwitchListTile.adaptive(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              title: const Text('Free trial'),
              subtitle: const Text(
                'Nyalakan bila layanan ini masih dalam masa free trial',
              ),
              value: isTrial,
              onChanged: onChanged,
            ),
    );
  }
}
