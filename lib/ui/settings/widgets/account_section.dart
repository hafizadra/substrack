import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/app_router.dart';

import '../../auth/view_models/auth_session_view_model.dart';
import '../view_models/sign_out_view_model.dart';
import 'sign_out_dialogs.dart';
import 'sync_status_tile.dart';

/// Bagian "Akun" di layar Pengaturan (US-01, tugas B.2.7): email yang sedang
/// dipakai, "Sinkronkan sekarang" dengan status sinkron (B.3.5), dan tombol
/// "Keluar".
///
/// Pintu masuk sementara ke Profil (US-17, tugas P.1.4, keputusan K1):
/// baris email bisa diketuk. Tata letak final (kartu akun di atas, Keluar
/// di bawah, architecture.md 7.3) dikerjakan di P.1.5. Baris Premium
/// sengaja belum ada (P.2); tidak ada tempat kosong untuknya.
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
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(AppRoutes.profile),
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

  /// Keluar (tugas B.3.6, S7): konfirmasi, putaran sinkronisasi dengan
  /// dialog proses, peringatan bila masih ada perubahan belum terkirim, lalu
  /// data di HP dihapus. Langkahnya ada di `SignOutViewModel`.
  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showAdaptiveDialog<bool>(
      context: context,
      builder: (context) => const SignOutConfirmDialog(),
    );
    if (confirmed != true || !context.mounted) return;

    final progressDone = Completer<void>();
    void closeProgress() {
      if (!progressDone.isCompleted) progressDone.complete();
    }

    unawaited(
      showAdaptiveDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => SignOutProgressDialog(done: progressDone.future),
      ),
    );
    final result = await ref
        .read(signOutViewModelProvider.notifier)
        .signOut(
          confirmDiscard: (unsent) async {
            closeProgress();
            if (!context.mounted) return false;
            final discard = await showAdaptiveDialog<bool>(
              context: context,
              builder: (_) => UnsentChangesDialog(unsent: unsent),
            );
            return discard ?? false;
          },
        );
    closeProgress();
    // Berhasil → redirect router membawa ke layar Masuk. 401 → layar Masuk
    // dengan pemberitahuan sesi berakhir.
    if (result != SignOutResult.failed || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Gagal keluar. Coba lagi.')));
  }
}
