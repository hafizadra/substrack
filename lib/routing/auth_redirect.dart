import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/auth_session.dart';
import 'app_router.dart' show AppRoutes;

/// Rute yang tidak membutuhkan sesi.
const _publicPaths = {AppRoutes.loading, AppRoutes.login, AppRoutes.register};

/// Nama query parameter di `/loading` yang menyimpan alamat tujuan.
const loadingFromParameter = 'from';

/// Aturan redirect login wajib (K2, US-01, tugas B.2.7).
///
/// Mengembalikan alamat tujuan baru, atau `null` bila [uri] boleh dibuka.
///
/// - Sesi masih dibaca dari HP dan belum pernah punya nilai → `/loading`,
///   dengan alamat tujuan disimpan di `?from=` supaya tidak hilang.
/// - Belum masuk (atau sesi error) → `/login`, kecuali sudah di `/login`
///   atau `/register`.
/// - Sudah masuk dan membuka `/login`, `/register`, atau `/loading` → ke
///   `from` bila aman, selain itu Dashboard.
///
/// Sesi yang sedang dimuat ulang tetapi masih punya nilai lama dibaca
/// sebagai nilai itu, supaya pengguna tidak terlempar ke `/loading`.
String? authRedirect(AsyncValue<AuthSession?> session, Uri uri) {
  final path = uri.path;
  if (session.isLoading && !session.hasValue) {
    if (path == AppRoutes.loading) return null;
    return Uri(
      path: AppRoutes.loading,
      queryParameters: {loadingFromParameter: uri.toString()},
    ).toString();
  }

  // `restoreSession` tidak pernah melempar; error dianggap belum masuk.
  final signedIn = !session.hasError && session.value != null;
  if (!signedIn) {
    return path == AppRoutes.login || path == AppRoutes.register
        ? null
        : AppRoutes.login;
  }

  if (!_publicPaths.contains(path)) return null;
  if (path == AppRoutes.loading) {
    final from = uri.queryParameters[loadingFromParameter];
    if (from != null && _isSafeTarget(from)) return from;
  }
  return AppRoutes.dashboard;
}

/// Hanya alamat di dalam aplikasi (diawali satu `/`) yang bukan rute login.
/// `//host` dan `https://…` ditolak supaya `from` tidak membawa keluar.
bool _isSafeTarget(String target) {
  if (!target.startsWith('/') || target.startsWith('//')) return false;
  final parsed = Uri.tryParse(target);
  if (parsed == null || parsed.hasScheme || parsed.hasAuthority) return false;
  return !_publicPaths.contains(parsed.path);
}
