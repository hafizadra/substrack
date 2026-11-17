import 'package:flutter/material.dart';

import '../view_models/dashboard_view_model.dart';

/// Kartu trial yang paling dekat berakhir; bisa diketuk ke detail.
class NearestTrialCard extends StatelessWidget {
  const NearestTrialCard({super.key, required this.trial, this.onTap});

  final NearestTrial trial;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final priceLabel = trial.priceAfterTrialLabel;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        leading: const Icon(Icons.hourglass_bottom),
        title: Text(trial.subscription.name),
        subtitle: Text(
          [trial.dueLabel, ?priceLabel].join('\n'),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        isThreeLine: priceLabel != null,
        trailing: onTap == null ? null : const Icon(Icons.chevron_right),
      ),
    );
  }
}
