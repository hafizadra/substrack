import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/app_router.dart';
import '../../auth/view_models/auth_session_view_model.dart';

/// Baris "SubsTrack Premium" di Pengaturan (tugas P.2, architecture.md 7.3),
/// tepat di bawah kartu akun dan di atas Sinkronisasi. Mengetuknya membuka
/// halaman Upgrade.
///
/// Kartu sendiri, tidak digabung ke dalam `AccountCard`: kartu akun
/// dibacakan pembaca layar sebagai satu node, jadi Premium di dalamnya akan
/// ikut terbaca sebagai bagian tombol Profil.
///
/// Tidak tampil bila belum masuk (hanya terjadi di test widget), sama
/// seperti kartu akun.
class PremiumTile extends ConsumerWidget {
  const PremiumTile({super.key});

  /// Untuk test: menemukan baris tanpa bergantung pada tipe widget.
  static const tileKey = Key('premiumTile');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider).value;
    if (session == null) return const SizedBox.shrink();
    return Card.filled(
      key: tileKey,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      clipBehavior: Clip.antiAlias,
      child: MergeSemantics(
        child: Semantics(
          hint: 'Membuka halaman Premium',
          child: ListTile(
            leading: ExcludeSemantics(
              child: Icon(
                Icons.workspace_premium_outlined,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            title: const Text(
              'SubsTrack Premium',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: const Text(
              'Multi-perangkat, ekspor, analisis',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(AppRoutes.premium),
          ),
        ),
      ),
    );
  }
}
