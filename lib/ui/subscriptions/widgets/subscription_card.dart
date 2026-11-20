import 'package:flutter/material.dart';

import '../../../domain/models/subscription_status.dart';
import '../view_models/subscription_list_view_model.dart';

/// Kartu satu langganan di daftar: nama, harga per siklus, sisa hari atau
/// tanggal perubahan status, dan label status. [onTap] dipanggil saat kartu diketuk.
class SubscriptionCard extends StatelessWidget {
  const SubscriptionCard({super.key, required this.item, this.onTap});

  final SubscriptionListItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    // Langganan yang tidak berjalan diredupkan lewat warna teks, bukan
    // Opacity, supaya kontrasnya tetap terbaca (NFR-04).
    final mainColor = item.isInactive ? colors.onSurfaceVariant : null;

    return Card.outlined(
      // Supaya efek riak ketukan tidak keluar dari sudut kartu.
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.subscription.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: mainColor,
                      ),
                      // Dua baris, supaya nama panjang tetap terbaca saat
                      // ukuran huruf sistem dibesarkan.
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (item.statusLabel case final label?) ...[
                    const SizedBox(width: 8),
                    _StatusChip(
                      label: label,
                      highlighted:
                          item.subscription.status == SubscriptionStatus.trial,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(
                item.priceLabel,
                style: theme.textTheme.bodyLarge?.copyWith(color: mainColor),
              ),
              // Sisa hari (ACTIVE, TRIAL) atau tanggal perubahan status
              // (PAUSED, CANCELLED, EXPIRED); tidak pernah keduanya.
              if (item.dueLabel ?? item.statusChangedLabel
                  case final secondary?) ...[
                const SizedBox(height: 4),
                Text(
                  secondary,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Label status kecil di pojok kartu. [highlighted] untuk trial, supaya
/// lebih menonjol daripada status tidak aktif.
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.highlighted});

  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final background = highlighted
        ? colors.tertiaryContainer
        : colors.surfaceContainerHighest;
    final foreground = highlighted
        ? colors.onTertiaryContainer
        : colors.onSurfaceVariant;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(color: foreground),
        ),
      ),
    );
  }
}
