import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/logic/reminder_planner.dart';
import '../../core/widgets/adaptive_segmented_control.dart';
import '../../core/widgets/state_views.dart';
import '../view_models/default_reminder_view_model.dart';

/// Nilai segmen "Mati". [AdaptiveSegmentedControl] tidak menerima `null`,
/// jadi "mati" diwakili 0 di widget ini saja.
const _off = 0;

/// Bagian "Pengingat bawaan" di layar Pengaturan (tugas 6.4b): nilai awal
/// pilihan pengingat di form tambah langganan.
class DefaultReminderSection extends ConsumerWidget {
  const DefaultReminderSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(defaultReminderViewModelProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pengingat bawaan',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Untuk langganan baru, pukul 09.00. Siklus mingguan paling lama '
            '3 hari sebelum.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          switch (selected) {
            AsyncData(:final value) => AdaptiveSegmentedControl<int>(
              segments: [
                for (final days in ReminderPlanner.allowedDays)
                  (value: days, label: '$days hari'),
                (value: _off, label: 'Mati'),
              ],
              selected: value ?? _off,
              onChanged: (days) => _select(context, ref, days),
            ),
            AsyncError() => ErrorView(
              message: 'Gagal memuat pengingat bawaan',
              onRetry: ref
                  .read(defaultReminderViewModelProvider.notifier)
                  .retry,
            ),
            _ => const LoadingView(),
          },
        ],
      ),
    );
  }

  Future<void> _select(BuildContext context, WidgetRef ref, int days) async {
    final saved = await ref
        .read(defaultReminderViewModelProvider.notifier)
        .select(days == _off ? null : days);
    if (saved || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan pengingat bawaan.')),
      );
  }
}
