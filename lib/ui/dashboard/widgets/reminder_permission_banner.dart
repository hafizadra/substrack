import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../view_models/reminder_banner_view_model.dart';

/// Banner "Pengingat tidak aktif" saat izin notifikasi mati (US-04 AC5,
/// BR-07). Tidak bisa ditutup; hilang sendiri setelah izin dinyalakan.
class ReminderPermissionBanner extends ConsumerWidget {
  const ReminderPermissionBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      color: colors.errorContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.notifications_off_outlined,
                  color: colors.onErrorContainer,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pengingat tidak aktif',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colors.onErrorContainer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Izin notifikasi mati, jadi kamu tidak diingatkan '
                        'sebelum tagihan atau akhir free trial.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onErrorContainer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // iOS bisa membuka halaman utama Settings tanpa bisa
                      // dideteksi (6.6 (a)), jadi petunjuk selalu tampil.
                      Text(
                        'Bila halaman notifikasi tidak langsung terbuka, cari '
                        'Subscription Tracker di pengaturan notifikasi HP.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onErrorContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: colors.onErrorContainer,
                ),
                onPressed: () => _enable(context, ref),
                child: const Text('Buka pengaturan'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _enable(BuildContext context, WidgetRef ref) async {
    final result = await ref
        .read(reminderBannerViewModelProvider.notifier)
        .enableReminders();
    if (!context.mounted) return;
    final message = switch (result) {
      EnableRemindersResult.granted => 'Pengingat aktif.',
      EnableRemindersResult.settingsUnavailable =>
        'Pengaturan tidak bisa dibuka. Cari Subscription Tracker di '
            'pengaturan notifikasi HP.',
      EnableRemindersResult.failed =>
        'Gagal meminta izin notifikasi. Coba lagi.',
      // Ditolak di dialog atau pengaturan sudah terbuka: banner sudah cukup.
      EnableRemindersResult.denied ||
      EnableRemindersResult.settingsOpened ||
      EnableRemindersResult.busy => null,
    };
    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
