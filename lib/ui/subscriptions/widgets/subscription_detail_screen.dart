import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/app_router.dart';
import '../../core/widgets/adaptive_dialog_action.dart';
import '../../core/widgets/state_views.dart';
import '../view_models/subscription_detail_view_model.dart';
import 'cancel_trial_dialog.dart';
import 'subscription_not_found_view.dart';

/// Detail satu langganan (US-05), dibuka dengan mengetuk kartu di daftar.
///
/// [id] `null` (misalnya bagian URL bukan angka) ditampilkan sama seperti
/// langganan yang tidak ada.
class SubscriptionDetailScreen extends ConsumerWidget {
  const SubscriptionDetailScreen({super.key, required this.id});

  final int? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = this.id;
    if (id == null) {
      return Scaffold(appBar: AppBar(), body: const SubscriptionNotFoundView());
    }

    final provider = subscriptionDetailViewModelProvider(id);
    final detail = ref.watch(provider);
    final loaded = detail.value;

    return Scaffold(
      appBar: AppBar(
        // Nama lengkap tampil sebagai judul di isi layar; di AppBar nama
        // panjang akan terpotong.
        title: const Text('Detail langganan'),
        actions: [
          if (loaded != null && loaded.canEdit)
            IconButton(
              onPressed: loaded.isDeleting
                  ? null
                  : () => context.push(AppRoutes.subscriptionEdit(id)),
              tooltip: 'Ubah',
              icon: const Icon(Icons.edit_outlined),
            ),
          if (loaded != null)
            IconButton(
              onPressed: loaded.isDeleting
                  ? null
                  : () => _confirmDelete(
                      context,
                      ref.read(provider.notifier),
                      loaded.subscription.name,
                    ),
              tooltip: 'Hapus',
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: detail.when(
        data: (detail) => detail == null
            ? const SubscriptionNotFoundView()
            : _DetailRows(name: detail.subscription.name, rows: detail.rows),
        error: (_, _) => ErrorView(
          message: 'Gagal memuat langganan',
          onRetry: ref.read(provider.notifier).retry,
        ),
        loading: () => const LoadingView(),
      ),
      bottomNavigationBar: loaded != null && loaded.canCancelTrial
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: OutlinedButton(
                  onPressed: loaded.isDeleting || loaded.isCancellingTrial
                      ? null
                      : () => _confirmCancelTrial(
                          context,
                          ref.read(provider.notifier),
                          loaded.subscription.name,
                        ),
                  child: const Text(
                    'Saya sudah membatalkan trial ini',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            )
          : null,
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    SubscriptionDetailViewModel viewModel,
    String name,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _DeleteDialog(name: name),
    );
    // Batal, atau dialog ditutup tanpa memilih: tidak ada yang dihapus
    // (US-05 AC3).
    if (confirmed != true) return;

    final deleted = await viewModel.delete();
    if (!context.mounted) return;
    if (deleted) {
      // Kembali ke daftar; daftar memakai Stream, jadi kartunya langsung
      // hilang (US-05 AC2).
      context.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menghapus. Coba lagi.')),
      );
    }
  }

  Future<void> _confirmCancelTrial(
    BuildContext context,
    SubscriptionDetailViewModel viewModel,
    String name,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => CancelTrialDialog(name: name),
    );
    if (confirmed != true) return;

    final cancelled = await viewModel.cancelTrial();
    if (!context.mounted) return;
    // Tetap di detail: Stream mengganti status menjadi Dibatalkan dan baris
    // trial hilang (US-12 AC4).
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          cancelled
              ? 'Trial ditandai sudah dibatalkan'
              : 'Gagal menyimpan. Coba lagi.',
        ),
      ),
    );
  }
}

/// Dialog konfirmasi hapus; bergaya iOS di iPhone dan Material di Android.
/// Ditutup dengan `true` bila pengguna menekan Hapus.
class _DeleteDialog extends StatelessWidget {
  const _DeleteDialog({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return AlertDialog.adaptive(
      title: const Text('Hapus langganan?'),
      content: Text('$name dan pengingatnya akan dihapus.'),
      actions: [
        AdaptiveDialogAction(
          label: 'Batal',
          onPressed: () => Navigator.of(context).pop(false),
        ),
        AdaptiveDialogAction(
          label: 'Hapus',
          isDestructive: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
  }
}

/// Nama langganan sebagai judul, lalu baris label–nilai detailnya.
class _DetailRows extends StatelessWidget {
  const _DetailRows({required this.name, required this.rows});

  final String name;
  final List<DetailRow> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Semantics(
            header: true,
            child: Text(name, style: theme.textTheme.headlineSmall),
          ),
        ),
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(row.value, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
      ],
    );
  }
}
