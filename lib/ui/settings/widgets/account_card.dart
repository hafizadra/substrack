import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/app_router.dart';
import '../../auth/view_models/auth_session_view_model.dart';

/// Kartu akun di paling atas Pengaturan (US-17 PR-1, tugas P.1.5;
/// architecture.md 7.3): lingkaran inisial, nama tampilan dan email, dan
/// chevron. Mengetuknya membuka Profil. Ini satu-satunya pintu ke Profil
/// (menggantikan baris email sementara K1 dari P.1.4).
///
/// Ada nama → judul nama, subjudul email. Tanpa nama → judul email,
/// subjudul "Atur profil".
///
/// Pembaca layar membacanya sebagai satu kesatuan (judul, subjudul, lalu
/// petunjuk "Membuka Profil"); lingkaran inisial disembunyikan karena hanya
/// hiasan yang mengulang huruf pertama judul.
///
/// Tidak tampil bila belum masuk (hanya terjadi di test widget).
class AccountCard extends ConsumerWidget {
  const AccountCard({super.key});

  /// Untuk test: menemukan kartu tanpa bergantung pada tipe widget.
  static const cardKey = Key('accountCard');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider).value;
    if (session == null) return const SizedBox.shrink();
    final name = session.displayName;
    return Card.filled(
      key: cardKey,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      clipBehavior: Clip.antiAlias,
      child: MergeSemantics(
        child: Semantics(
          hint: 'Membuka Profil',
          child: ListTile(
            leading: ExcludeSemantics(
              child: CircleAvatar(
                child: Text(accountInitial(name, session.email)),
              ),
            ),
            title: Text(
              name ?? session.email,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              name == null ? 'Atur profil' : session.email,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(AppRoutes.profile),
          ),
        ),
      ),
    );
  }
}

/// Huruf di lingkaran kartu akun: karakter pertama nama tampilan, atau email
/// bila nama kosong, dalam huruf kapital.
///
/// Diambil per *grapheme* (`characters`), bukan per unit UTF-16 (`[0]`),
/// supaya emoji di awal nama tidak terpotong setengah.
@visibleForTesting
String accountInitial(String? displayName, String email) {
  final source = displayName ?? email;
  final characters = source.characters;
  return characters.isEmpty ? '' : characters.first.toUpperCase();
}
