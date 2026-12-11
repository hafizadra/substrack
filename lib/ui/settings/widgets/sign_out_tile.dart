import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/view_models/auth_session_view_model.dart';
import '../view_models/sign_out_view_model.dart';
import 'sign_out_dialogs.dart';

/// Baris "Keluar" di paling bawah Pengaturan, terpisah dari baris lain
/// (tugas P.1.5, architecture.md 7.3). Logikanya dipindah apa adanya dari
/// bagian Akun lama (B.2.7, B.3.6).
///
/// Tidak tampil bila belum masuk (hanya terjadi di test widget).
class SignOutTile extends ConsumerWidget {
  const SignOutTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider).value;
    if (session == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    // Garis pemisah ikut di sini supaya tidak tertinggal saat belum masuk.
    return Column(
      children: [
        const Divider(),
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
