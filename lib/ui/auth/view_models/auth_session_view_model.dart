import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../domain/models/auth_failure.dart';
import '../../../domain/models/auth_session.dart';

part 'auth_session_view_model.g.dart';

/// Sesi yang sedang aktif di aplikasi (US-01, tugas B.2.5).
///
/// `null` = belum masuk. Saat pertama dibaca, sesi dipulihkan dari HP lewat
/// `restoreSession` (tanpa request ke server, tidak pernah melempar).
/// `keepAlive`: sesi tetap diingat walaupun tidak ada layar yang membacanya.
///
/// Router membaca sesi ini untuk redirect login wajib (B.2.7). Alasan keluar
/// (sesi berakhir) ditambahkan di B.2.8.
@Riverpod(keepAlive: true)
class AuthSessionNotifier extends _$AuthSessionNotifier {
  /// Sesi dari [signedIn] yang masuk saat [build] masih membaca HP.
  AuthSession? _signedInDuringRestore;

  @override
  Future<AuthSession?> build() async {
    _signedInDuringRestore = null;
    final restored = await ref.watch(authRepositoryProvider).restoreSession();
    // Riverpod tetap memakai hasil build walaupun state sudah diganti
    // selama menunggu. Tanpa ini, pembacaan HP yang lambat (sesi lama atau
    // null) menimpa login yang baru saja berhasil.
    return _signedInDuringRestore ?? restored;
  }

  /// Dipanggil setelah login berhasil; sesi sudah tersimpan di HP oleh
  /// repository.
  void signedIn(AuthSession session) {
    _signedInDuringRestore = session;
    state = AsyncData(session);
  }

  /// Keluar (tugas B.2.7): sesi di HP dihapus, tanpa request ke server. Data
  /// langganan dan pengingat tidak disentuh (K3).
  ///
  /// `false` bila sesi gagal dihapus. Pengguna tetap masuk, supaya tidak
  /// terlihat keluar padahal token masih tersimpan. Selama proses, state
  /// sengaja tidak dijadikan loading: router akan memantulkannya ke
  /// `/loading`.
  Future<bool> signOut() async {
    try {
      await ref.read(authRepositoryProvider).logout();
    } on AuthFailure {
      return false;
    }
    _signedInDuringRestore = null;
    state = const AsyncData(null);
    return true;
  }
}
