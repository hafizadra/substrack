import 'package:flutter/material.dart';

/// Kartu total pengeluaran (US-07): rata-rata per bulan sebagai angka
/// utama, total tahunan sebagai keterangan.
class DashboardTotalsCard extends StatelessWidget {
  const DashboardTotalsCard({
    super.key,
    required this.monthlyLabel,
    required this.annualLabel,
  });

  /// Contoh "Rp200.000".
  final String monthlyLabel;

  /// Contoh "Rp2.400.000".
  final String annualLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rata-rata per bulan',
              style: theme.textTheme.titleSmall?.copyWith(
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              monthlyLabel,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: colors.onPrimaryContainer,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'setara $annualLabel per tahun',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Dari langganan yang aktif saat ini',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onPrimaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
