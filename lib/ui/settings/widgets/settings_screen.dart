import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../view_models/settings_view_model.dart';
import 'account_card.dart';
import 'default_reminder_section.dart';
import 'pending_notifications_dialog.dart';
import 'server_check_tile.dart';
import 'sign_out_tile.dart';
import 'sync_section.dart';

/// Tab Pengaturan, tata letak final (keputusan P9, tugas P.1.5,
/// architecture.md 7.3): kartu akun (US-17) → Sinkronisasi (B.3.5) →
/// pengingat bawaan (tugas 6.4b) → Keluar sendirian di bawah (B.2.7, B.3.6),
/// ditambah alat uji pengembang di mode debug (notifikasi dan cek server
/// sejak B.2.1).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.showDebugTools = kDebugMode});

  /// Menampilkan alat uji pengembang. Bawaan: hanya di mode debug, jadi
  /// tidak ikut di build release.
  final bool showDebugTools;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          const AccountCard(),
          // P.2: baris "SubsTrack Premium" disisipkan di sini, di antara
          // kartu akun dan Sinkronisasi. Sampai itu, sengaja tidak ada tempat
          // kosong (keputusan T2).
          const SyncSection(),
          const DefaultReminderSection(),
          const SignOutTile(),
          if (showDebugTools) ...const [
            Divider(),
            _TestNotificationTile(),
            _PendingNotificationsTile(),
            ServerCheckTile(),
          ],
        ],
      ),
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
        'Izin notifikasi ditolak. Aktifkan di Pengaturan HP.',
      TestNotificationResult.failed => 'Gagal menjadwalkan notifikasi uji.',
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

/// Tombol debug untuk melihat notifikasi yang menunggu jadwal, supaya hasil
/// tugas 6.2 bisa diperiksa tanpa adb (misalnya di iOS Simulator).
class _PendingNotificationsTile extends ConsumerWidget {
  const _PendingNotificationsTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      leading: const Icon(Icons.schedule_outlined),
      title: const Text('Lihat notifikasi terjadwal'),
      subtitle: const Text('Debug: ID, judul, dan isi'),
      onTap: () => _show(context, ref),
    );
  }

  Future<void> _show(BuildContext context, WidgetRef ref) async {
    final notifications = await ref
        .read(settingsViewModelProvider.notifier)
        .loadPendingNotifications();
    if (!context.mounted) return;
    if (notifications == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Gagal memuat notifikasi terjadwal.')),
        );
      return;
    }
    await showPendingNotificationsDialog(context, notifications);
  }
}
