import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/app_router.dart';
import '../../auth/view_models/auth_session_view_model.dart';

/// Baris debug "Layar Masuk (sementara)" (tugas B.2.5), khusus mode debug.
///
/// Pintu masuk ke layar Masuk sebelum redirect B.2.7 ada, sekaligus
/// menampilkan sesi yang tersimpan, supaya terlihat bahwa sesi tetap ada
/// setelah aplikasi ditutup dan dibuka lagi.
class LoginDebugTile extends ConsumerWidget {
  const LoginDebugTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    return ListTile(
      leading: const Icon(Icons.login),
      title: const Text('Layar Masuk (sementara)'),
      subtitle: Text(switch (session) {
        AsyncData(value: final s?) => 'Masuk sebagai ${s.email}',
        AsyncData() => 'Belum masuk',
        AsyncError() => 'Sesi tidak terbaca',
        AsyncLoading() => 'Membaca sesi…',
      }),
      onTap: () => context.push(AppRoutes.login),
    );
  }
}
