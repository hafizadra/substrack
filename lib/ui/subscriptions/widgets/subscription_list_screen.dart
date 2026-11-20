import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/app_router.dart';
import '../../core/widgets/adaptive_segmented_control.dart';
import '../../core/widgets/state_views.dart';
import '../view_models/subscription_list_view_model.dart';
import 'subscription_card.dart';

/// Tab Langganan dengan pilihan "Aktif | Tidak aktif" (US-06 AC2).
///
/// "Aktif" terurut tanggal pembayaran terdekat; "Tidak aktif" terurut
/// perubahan status terbaru.
class SubscriptionListScreen extends ConsumerWidget {
  const SubscriptionListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listState = ref.watch(subscriptionListViewModelProvider);
    final viewModel = ref.read(subscriptionListViewModelProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Langganan'),
        bottom: PreferredSize(
          // Kontrol segmen ditambah jarak bawah 8 dp.
          preferredSize: const Size.fromHeight(
            AdaptiveSegmentedControl.height + 8,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: AdaptiveSegmentedControl(
              segments: const [
                (value: SubscriptionListFilter.active, label: 'Aktif'),
                (value: SubscriptionListFilter.inactive, label: 'Tidak aktif'),
              ],
              selected:
                  listState.value?.filter ?? SubscriptionListFilter.active,
              // Hanya bisa diganti setelah daftar dimuat.
              onChanged: listState is AsyncData ? viewModel.setFilter : null,
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push(AppRoutes.subscriptionNew),
        tooltip: 'Tambah langganan',
        child: const Icon(Icons.add),
      ),
      body: listState.when(
        data: (listState) => listState.items.isEmpty
            ? _EmptyFilterView(filter: listState.filter)
            : _SubscriptionList(items: listState.items),
        error: (_, _) => ErrorView(
          message: 'Gagal memuat langganan',
          onRetry: viewModel.retry,
        ),
        loading: () => const LoadingView(),
      ),
    );
  }
}

/// Tampilan kosong, berbeda untuk tiap pilihan.
class _EmptyFilterView extends StatelessWidget {
  const _EmptyFilterView({required this.filter});

  final SubscriptionListFilter filter;

  @override
  Widget build(BuildContext context) {
    return switch (filter) {
      SubscriptionListFilter.active => const EmptyView(
        icon: Icons.receipt_long_outlined,
        title: 'Belum ada langganan aktif',
        message: 'Ketuk + untuk menambahkan langganan.',
      ),
      SubscriptionListFilter.inactive => const EmptyView(
        icon: Icons.inventory_2_outlined,
        title: 'Belum ada langganan tidak aktif',
        message:
            'Langganan yang dijeda, dibatalkan, atau berakhir tampil di sini.',
      ),
    };
  }
}

class _SubscriptionList extends StatelessWidget {
  const _SubscriptionList({required this.items});

  final List<SubscriptionListItem> items;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      // Ruang bawah agar kartu terakhir tidak tertutup FAB.
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = items[index];
        return SubscriptionCard(
          item: item,
          onTap: switch (item.subscription.id) {
            final id? => () => context.push(AppRoutes.subscriptionDetail(id)),
            // Langganan dari repository selalu punya id.
            null => null,
          },
        );
      },
    );
  }
}
