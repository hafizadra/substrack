import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../view_models/sync_status_view_model.dart';

/// Baris "Sinkronkan sekarang" di bagian Akun (tugas B.3.5, SY-8, SY-10):
/// waktu sinkron terakhir, jumlah perubahan belum terkirim, dan jumlah
/// langganan yang gagal disinkronkan. Mengetuknya menjalankan satu putaran;
/// hasilnya tampil sebagai SnackBar.
class SyncStatusTile extends ConsumerWidget {
  const SyncStatusTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(syncNowViewModelProvider.select((s) => s.message), (_, message) {
      if (message == null) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    });
    final isSyncing = ref.watch(
      syncNowViewModelProvider.select((s) => s.isSyncing),
    );
    final status = ref.watch(syncStatusViewModelProvider).value;
    final theme = Theme.of(context);
    return ListTile(
      leading: const Icon(Icons.sync),
      title: const Text('Sinkronkan sekarang'),
      subtitle: status == null
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(status.lastSyncedText),
                if (status.pendingText case final pending?) Text(pending),
                if (status.failedText case final failed?)
                  Text(
                    failed,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
              ],
            ),
      trailing: isSyncing
          ? const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator.adaptive(strokeWidth: 2),
            )
          : null,
      enabled: !isSyncing,
      onTap: () => ref.read(syncNowViewModelProvider.notifier).sync(),
    );
  }
}
