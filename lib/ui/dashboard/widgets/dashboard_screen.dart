import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/app_router.dart';
import '../../core/widgets/state_views.dart';
import '../view_models/dashboard_view_model.dart';
import '../view_models/reminder_banner_view_model.dart';
import 'dashboard_totals_card.dart';
import 'nearest_trial_card.dart';
import 'reminder_permission_banner.dart';

/// Tab Dashboard: banner izin notifikasi (US-04 AC5), total pengeluaran
/// bulanan dan tahunan (US-07), jumlah langganan aktif, dan trial yang paling
/// dekat berakhir.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardViewModelProvider);
    final showBanner =
        ref.watch(reminderBannerViewModelProvider).value ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: summary.when(
        data: (summary) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (showBanner) ...[
              const ReminderPermissionBanner(),
              const SizedBox(height: 16),
            ],
            DashboardTotalsCard(
              monthlyLabel: summary.monthlyLabel,
              annualLabel: summary.annualLabel,
            ),
            const SizedBox(height: 16),
            if (summary.hasSubscriptions)
              _SummarySection(summary: summary)
            else ...[
              const SizedBox(height: 8),
              _AddFirstSubscription(
                showHint: summary.showFirstSubscriptionHint,
              ),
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

/// Jumlah langganan aktif dan trial terdekat.
class _SummarySection extends StatelessWidget {
  const _SummarySection({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final trial = summary.nearestTrial;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.check_circle_outline),
            title: const Text('Langganan aktif'),
            trailing: Text(
              '${summary.activeCount}',
              style: theme.textTheme.titleLarge,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Trial terdekat', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (trial == null)
          Text(
            'Tidak ada free trial yang berjalan.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          )
        else
          NearestTrialCard(
            trial: trial,
            onTap: switch (trial.subscription.id) {
              final id? => () => context.push(AppRoutes.subscriptionDetail(id)),
              // Langganan dari repository selalu punya id.
              null => null,
            },
          ),
      ],
    );
  }
}

/// Ajakan menambah langganan saat belum ada data sama sekali, dengan
/// petunjuk satu kali bila pengguna belum pernah menyimpan langganan (tugas
/// 7.5b).
class _AddFirstSubscription extends StatelessWidget {
  const _AddFirstSubscription({required this.showHint});

  final bool showHint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        const EmptyView(
          icon: Icons.receipt_long_outlined,
          title: 'Belum ada langganan',
          message: 'Tambahkan langganan untuk melihat total pengeluaranmu.',
        ),
        if (showHint) ...[
          Text(
            'Mulai dari sini: catat langganan pertamamu.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.primary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
        ],
        FilledButton.icon(
          onPressed: () => context.push(AppRoutes.subscriptionNew),
          icon: const Icon(Icons.add),
          label: const Text('Tambah langganan'),
        ),
      ],
    );
  }
}
