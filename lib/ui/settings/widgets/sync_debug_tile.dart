import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../view_models/sync_debug_view_model.dart';

/// Baris debug "Sinkronkan (debug)" (tugas B.3.3, B.3.4), khusus mode
/// debug: mengirim antrean perubahan lalu menarik daftar server sebelum ada
/// pemicu otomatis.
class SyncDebugTile extends ConsumerWidget {
  const SyncDebugTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(syncDebugViewModelProvider.select((s) => s.message), (
      _,
      message,
    ) {
      if (message == null) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    });
    final state = ref.watch(syncDebugViewModelProvider);
    return ListTile(
      leading: const Icon(Icons.sync),
      title: const Text('Sinkronkan (debug)'),
      subtitle: Text(state.message ?? 'Debug: kirim dan tarik perubahan'),
      trailing: state.isSyncing
          ? const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator.adaptive(strokeWidth: 2),
            )
          : TextButton(
              onPressed: () =>
                  ref.read(syncDebugViewModelProvider.notifier).sync(),
              child: const Text('Sinkronkan'),
            ),
    );
  }
}
