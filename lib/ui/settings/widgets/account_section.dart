import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/view_models/auth_session_view_model.dart';
import '../../core/widgets/adaptive_dialog_action.dart';
import 'sync_status_tile.dart';

/// Bagian "Akun" di layar Pengaturan (US-01, tugas B.2.7): email yang sedang
/// dipakai, "Sinkronkan sekarang" dengan status sinkron (B.3.5), dan tombol
/// "Keluar".
///
/// Urutan yang direncanakan (architecture.md 7.3): email → "Profil" (US-17)
/// → "SubsTrack Premium" (prototipe) → "Keluar". Baris Profil dan Premium
/// sengaja belum ada; tidak ada tempat kosong untuknya.
///
/// Tidak tampil bila belum masuk. Lewat router hal itu tidak terjadi, karena
/// Pengaturan hanya bisa dibuka setelah masuk.
class AccountSection extends ConsumerWidget {
  const AccountSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider).value;
    if (session == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text('Akun', style: theme.textTheme.titleMedium),
        ),
        ListTile(
          leading: const Icon(Icons.account_circle_outlined),
          title: Text(session.email),
          subtitle: const Text('Akun yang sedang dipakai'),
        ),
        const SyncStatusTile(),
        ListTile(
          leading: Icon(Icons.logout, color: theme.colorScheme.error),
          title: Text(
            'Keluar',
            style: TextStyle(color: theme.colorScheme.error),
          ),
          onTap: () => _signOut(context, ref),
        ),
      ],
    );
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showAdaptiveDialog<bool>(
      context: context,
      builder: (context) => const _SignOutDialog(),
    );
    if (confirmed != true) return;
    // Berhasil → redirect router membawa ke layar Masuk.
    final success = await ref.read(authSessionProvider.notifier).signOut();
    if (success || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Gagal keluar. Coba lagi.')));
  }
}

/// Konfirmasi keluar. Hasil `true` bila pengguna memilih "Keluar".
class _SignOutDialog extends StatelessWidget {
  const _SignOutDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog.adaptive(
      title: const Text('Keluar dari akun?'),
      content: const Text('Data langganan di HP ini tetap tersimpan.'),
      actions: [
        AdaptiveDialogAction(
          label: 'Batal',
          onPressed: () => Navigator.of(context).pop(false),
        ),
        AdaptiveDialogAction(
          label: 'Keluar',
          isDestructive: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
  }
}
