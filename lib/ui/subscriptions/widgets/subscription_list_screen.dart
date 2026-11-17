import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/state_views.dart';
import '../view_models/subscription_list_view_model.dart';
import 'subscription_card.dart';

/// Tab Langganan: semua langganan, terurut tanggal pembayaran terdekat.
class SubscriptionListScreen extends ConsumerWidget {
  const SubscriptionListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(subscriptionListViewModelProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Langganan')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAddForm(context),
        tooltip: 'Tambah langganan',
        child: const Icon(Icons.add),
      ),
      body: items.when(
        data: (items) => items.isEmpty
            ? const EmptyView(
                icon: Icons.receipt_long_outlined,
                title: 'Belum ada langganan',
                message: 'Ketuk + untuk menambahkan langganan pertamamu.',
              )
            : ListView.separated(
                // Ruang bawah agar kartu terakhir tidak tertutup FAB.
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) =>
                    SubscriptionCard(item: items[index]),
              ),
        error: (_, _) => ErrorView(
          message: 'Gagal memuat langganan',
          onRetry: () =>
              ref.read(subscriptionListViewModelProvider.notifier).retry(),
        ),
        loading: () => const LoadingView(),
      ),
    );
  }

  void _openAddForm(BuildContext context) {
    // Tugas 3.2: ganti dengan context.push('/subscriptions/new').
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Form tambah belum tersedia')));
  }
}
