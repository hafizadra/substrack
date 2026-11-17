import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/app_router.dart';
import '../../core/widgets/state_views.dart';
import '../view_models/dashboard_view_model.dart';
import 'dashboard_totals_card.dart';

/// Tab Dashboard: total pengeluaran bulanan dan tahunan (US-07).
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardViewModelProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: summary.when(
        data: (summary) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DashboardTotalsCard(
              monthlyLabel: summary.monthlyLabel,
              annualLabel: summary.annualLabel,
            ),
            if (!summary.hasSubscriptions) ...[
              const SizedBox(height: 24),
              const _AddFirstSubscription(),
            ],
          ],
        ),
        error: (_, _) => ErrorView(
          message: 'Gagal memuat ringkasan',
          onRetry: () => ref.read(dashboardViewModelProvider.notifier).retry(),
        ),
        loading: () => const LoadingView(),
      ),
    );
  }
}

/// Ajakan menambah langganan saat belum ada data sama sekali.
class _AddFirstSubscription extends StatelessWidget {
  const _AddFirstSubscription();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const EmptyView(
          icon: Icons.receipt_long_outlined,
          title: 'Belum ada langganan',
          message: 'Tambahkan langganan untuk melihat total pengeluaranmu.',
        ),
        FilledButton.icon(
          onPressed: () => context.push(AppRoutes.subscriptionNew),
          icon: const Icon(Icons.add),
          label: const Text('Tambah langganan'),
        ),
      ],
    );
  }
}
