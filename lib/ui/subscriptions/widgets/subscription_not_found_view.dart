import 'package:flutter/material.dart';

import '../../core/widgets/state_views.dart';

/// Isi layar detail dan form ubah bila langganannya tidak ada (id salah atau
/// sudah dihapus).
class SubscriptionNotFoundView extends StatelessWidget {
  const SubscriptionNotFoundView({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyView(
      icon: Icons.search_off,
      title: 'Langganan tidak ditemukan',
      message: 'Mungkin sudah dihapus.',
    );
  }
}
