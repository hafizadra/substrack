import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../domain/models/auth_session.dart';

part 'auth_session_view_model.g.dart';

/// Sesi yang sedang aktif di aplikasi (US-01, tugas B.2.5).
///
/// `null` = belum masuk. Saat pertama dibaca, sesi dipulihkan dari HP lewat
/// `restoreSession` (tanpa request ke server, tidak pernah melempar).
/// `keepAlive`: sesi tetap diingat walaupun tidak ada layar yang membacanya.
///
/// Keluar, redirect router, dan alasan keluar ditambahkan di B.2.7 dan B.2.8.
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
}
