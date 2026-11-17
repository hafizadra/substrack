import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/subscription_status.dart';
import '../../../routing/app_router.dart';
import '../../core/widgets/state_views.dart';
import '../view_models/subscription_detail_view_model.dart';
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
        title: Text(loaded?.subscription.name ?? ''),
        actions: [
          // Disembunyikan untuk TRIAL: form belum punya kolom trial.
          // Tugas 5.1: tampilkan juga untuk TRIAL.
          if (loaded != null &&
              loaded.subscription.status != SubscriptionStatus.trial)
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
            : _DetailRows(rows: detail.rows),
        error: (_, _) => ErrorView(
          message: 'Gagal memuat langganan',
          onRetry: ref.read(provider.notifier).retry,
        ),
        loading: () => const LoadingView(),
      ),
      // Tugas 5.2: tombol "Saya sudah membatalkan trial ini" untuk TRIAL.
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
        _DialogAction(
          label: 'Batal',
          onPressed: () => Navigator.of(context).pop(false),
        ),
        _DialogAction(
          label: 'Hapus',
          isDestructive: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
  }
}

/// Tombol di [AlertDialog.adaptive]: `CupertinoDialogAction` di iOS,
/// `TextButton` di platform lain. [isDestructive] diberi warna merah.
class _DialogAction extends StatelessWidget {
  const _DialogAction({
    required this.label,
    required this.onPressed,
    this.isDestructive = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return switch (theme.platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => CupertinoDialogAction(
        onPressed: onPressed,
        isDestructiveAction: isDestructive,
        child: Text(label),
      ),
      _ => TextButton(
        onPressed: onPressed,
        style: isDestructive
            ? TextButton.styleFrom(foregroundColor: theme.colorScheme.error)
            : null,
        child: Text(label),
      ),
    };
  }
}

/// Baris label–nilai detail langganan.
class _DetailRows extends StatelessWidget {
  const _DetailRows({required this.rows});

  final List<DetailRow> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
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
