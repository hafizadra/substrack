import 'package:flutter/material.dart';

/// Kartu total pengeluaran bulanan dan tahunan (US-07).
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
              'Total per bulan',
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
            const SizedBox(height: 16),
            Text(
              'Total per tahun',
              style: theme.textTheme.titleSmall?.copyWith(
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              annualLabel,
              style: theme.textTheme.titleLarge?.copyWith(
                color: colors.onPrimaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
