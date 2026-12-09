import 'dart:async';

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
/// Router membaca sesi ini untuk redirect login wajib (B.2.7).
///
/// Tugas B.2.8:
/// - Sesi yang dipulihkan diperiksa ke server (`GET /auth/me`) di latar
///   belakang, tanpa menahan layar. 200 → email diperbarui; gagal jaringan
///   atau 5xx → diabaikan, tetap masuk (K4).
/// - Token yang ditolak server (kabar dari `AuthInterceptor`) mengeluarkan
///   pengguna dan mengisi [sessionNoticeProvider].
@Riverpod(keepAlive: true)
class AuthSessionNotifier extends _$AuthSessionNotifier {
  /// Sesi dari [signedIn] yang masuk saat [build] masih membaca HP.
  AuthSession? _signedInDuringRestore;

  /// Token yang sedang dikeluarkan, supaya beberapa 401 bersamaan hanya
  /// menghapus sesi sekali.
  String? _expiringToken;

  @override
  Future<AuthSession?> build() async {
    _signedInDuringRestore = null;
    _expiringToken = null;
    final subscription = ref
        .watch(sessionRejectionSignalProvider)
        .rejectedTokens
        .listen((token) => unawaited(_onTokenRejected(token)));
    ref.onDispose(subscription.cancel);

    final restored = await ref.watch(authRepositoryProvider).restoreSession();
    // Riverpod tetap memakai hasil build walaupun state sudah diganti
    // selama menunggu. Tanpa ini, pembacaan HP yang lambat (sesi lama atau
    // null) menimpa login yang baru saja berhasil.
    final signedInMeanwhile = _signedInDuringRestore;
    if (signedInMeanwhile != null) return signedInMeanwhile;
    if (restored != null) unawaited(_verifyRestored(restored));
    return restored;
  }

  /// Dipanggil setelah login berhasil; sesi sudah tersimpan di HP oleh
  /// repository.
  void signedIn(AuthSession session) {
    _signedInDuringRestore = session;
    state = AsyncData(session);
    ref.read(sessionNoticeProvider.notifier).clear();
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
    ref.read(sessionNoticeProvider.notifier).clear();
    return true;
  }

  /// `GET /auth/me` untuk sesi yang dipulihkan dari HP, setelah [build]
  /// selesai. 401 `UNAUTHORIZED` tidak ditangani di sini: `AuthInterceptor`
  /// sudah mengabarkannya ke [_onTokenRejected].
  Future<void> _verifyRestored(AuthSession restored) async {
    final repository = ref.read(authRepositoryProvider);
    // Menunggu build selesai, supaya state sudah berisi sesi ini.
    await future;
    if (!ref.mounted || !_isCurrentToken(restored.accessToken)) return;
    final AuthSession profile;
    try {
      profile = await repository.fetchProfile(restored);
    } on AuthFailure {
      // Server mati, 5xx, atau sesi berakhir (ditangani lewat sinyal).
      return;
    }
    // Pengguna bisa keluar atau berganti akun selama request berjalan.
    if (!ref.mounted || !_isCurrentToken(profile.accessToken)) return;
    if (state.value != profile) state = AsyncData(profile);
  }

  /// Server menolak [token] (401 `UNAUTHORIZED`): sesi di HP dihapus,
  /// pengguna keluar, dan pemberitahuan diisi. Data langganan dan pengingat
  /// tidak disentuh (K3).
  ///
  /// Diabaikan bila [token] bukan token sesi saat ini (sudah keluar, atau
  /// sudah masuk lagi dengan token baru) atau sedang dikeluarkan.
  ///
  /// Berbeda dengan [signOut], pengguna tetap dikeluarkan walau sesi gagal
  /// dihapus dari HP: server sudah menyatakan token itu tidak sah, jadi
  /// tetap masuk hanya menghasilkan 401 berulang. Kegagalannya dicatat oleh
  /// repository (tanpa token). Token yang tertinggal ditimpa login berikutnya,
  /// atau ditolak lagi oleh `GET /auth/me` saat aplikasi dibuka.
  Future<void> _onTokenRejected(String token) async {
    final repository = ref.read(authRepositoryProvider);
    await future;
    if (!ref.mounted || !_isCurrentToken(token) || _expiringToken == token) {
      return;
    }
    _expiringToken = token;
    try {
      await repository.logout();
    } on AuthFailure {
      // Tetap keluar; lihat dokumentasi di atas.
    }
    if (!ref.mounted) return;
    _expiringToken = null;
    // Login baru selama penghapusan berjalan tidak dibatalkan.
    if (!_isCurrentToken(token)) return;
    _signedInDuringRestore = null;
    state = const AsyncData(null);
    ref
        .read(sessionNoticeProvider.notifier)
        .show(const SessionExpired().message);
  }

  bool _isCurrentToken(String token) => state.value?.accessToken == token;
}

/// Pemberitahuan di layar Masuk setelah sesi berakhir (tugas B.2.8).
///
/// Satu nilai, bukan antrean: beberapa 401 bersamaan tetap menghasilkan
/// satu pemberitahuan. Dikosongkan saat berhasil masuk atau keluar.
@Riverpod(keepAlive: true)
class SessionNotice extends _$SessionNotice {
  @override
  String? build() => null;

  void show(String message) => state = message;

  void clear() => state = null;
}
