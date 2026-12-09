import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/services/server_health_service.dart';
import '../view_models/server_check_view_model.dart';

/// Baris debug "Server: … [Cek server]" (tugas B.2.1), khusus mode debug.
class ServerCheckTile extends ConsumerWidget {
  const ServerCheckTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(serverCheckViewModelProvider);
    return ListTile(
      leading: const Icon(Icons.dns_outlined),
      title: Text('Server: ${state.baseUrl}'),
      subtitle: Text(switch (state.result) {
        null => 'Debug: alamat yang tertanam di build ini',
        ServerHealth.connected => 'Server terhubung',
        ServerHealth.unreachable => 'Server tidak dapat dihubungi',
        ServerHealth.unhealthy =>
          'Server menjawab, tetapi tidak dalam keadaan UP',
      }),
      trailing: state.isChecking
          ? const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator.adaptive(strokeWidth: 2),
            )
          : TextButton(
              onPressed: () =>
                  ref.read(serverCheckViewModelProvider.notifier).check(),
              child: const Text('Cek server'),
            ),
    );
  }
}
