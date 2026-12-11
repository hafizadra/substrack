import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/view_models/auth_session_view_model.dart';
import 'sync_status_tile.dart';

/// Bagian "Sinkronisasi" di Pengaturan (tugas P.1.5, architecture.md 7.3):
/// judul bagian dan baris "Sinkronkan sekarang" dengan status sinkron
/// (B.3.5), langsung di bawah kartu akun.
///
/// Tidak tampil bila belum masuk (hanya terjadi di test widget).
class SyncSection extends ConsumerWidget {
  const SyncSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider).value;
    if (session == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(
            'Sinkronisasi',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SyncStatusTile(),
      ],
    );
  }
}
