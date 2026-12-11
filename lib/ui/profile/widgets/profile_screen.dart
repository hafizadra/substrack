import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/app_router.dart';
import '../../auth/view_models/auth_session_view_model.dart';
import 'profile_widgets.dart';

/// Layar Profil (US-17 PR-1, tugas P.1.4): baris Nama, Email, dan Ubah
/// password, masing-masing membuka layar ubah sendiri (P10).
///
/// Tanpa ViewModel: datanya sudah ada di sesi.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      // Belum masuk hanya terjadi sekejap saat keluar; router lalu membawa
      // ke layar Masuk.
      body: session == null
          ? const SizedBox.shrink()
          : ListView(
              children: [
                ProfileRow(
                  label: 'Nama',
                  value: session.displayName,
                  placeholder: 'Belum diisi',
                  onTap: () => _open(context, AppRoutes.profileName),
                ),
                ProfileRow(
                  label: 'Email',
                  value: session.email,
                  onTap: () => _open(context, AppRoutes.profileEmail),
                ),
                ProfileRow(
                  label: 'Ubah password',
                  onTap: () => _open(context, AppRoutes.profilePassword),
                ),
              ],
            ),
    );
  }

  /// Membuka layar ubah dan menunggu hasilnya: pesan berhasil dari
  /// `context.pop(pesan)`, atau `null` bila ditutup tanpa menyimpan.
  ///
  /// Tidak memanggil `hideCurrentSnackBar` (pelajaran MTS-06): pesan masuk
  /// antrean di belakang pemberitahuan sinkronisasi, bukan menimpanya.
  Future<void> _open(BuildContext context, String route) async {
    final message = await context.push<String>(route);
    if (message == null || !context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
