import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../view_models/settings_view_model.dart';

/// Tab Pengaturan. Isi diisi di tugas 6.4.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.showDebugTools = kDebugMode});

  /// Menampilkan alat uji pengembang. Bawaan: hanya di mode debug, jadi
  /// tidak ikut di build release.
  final bool showDebugTools;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: showDebugTools
          ? ListView(children: const [_TestNotificationTile()])
          : const Center(child: Text('Pengaturan akan tampil di sini.')),
    );
  }
}

/// Tombol uji manual pengingat (tugas 6.1, 6.5), khusus mode debug.
class _TestNotificationTile extends ConsumerWidget {
  const _TestNotificationTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSending = ref.watch(settingsViewModelProvider);
    return ListTile(
      leading: const Icon(Icons.notifications_active_outlined),
      title: const Text('Kirim notifikasi uji'),
      subtitle: const Text('Debug: muncul sekitar 1 menit lagi'),
      trailing: isSending
          ? const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator.adaptive(strokeWidth: 2),
            )
          : null,
      enabled: !isSending,
      onTap: () => _send(context, ref),
    );
  }

  Future<void> _send(BuildContext context, WidgetRef ref) async {
    final result = await ref
        .read(settingsViewModelProvider.notifier)
        .sendTestNotification();
    if (!context.mounted) return;
    final message = switch (result) {
      TestNotificationResult.scheduled =>
        'Notifikasi uji dijadwalkan. Keluar dari aplikasi dan tunggu.',
      TestNotificationResult.permissionDenied =>
        'Izin notifikasi ditolak. Aktifkan di pengaturan HP.',
      TestNotificationResult.failed => 'Gagal menjadwalkan notifikasi uji.',
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
