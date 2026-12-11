import 'dart:async';
import 'dart:developer';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../data/repositories/auth_repository.dart';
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
///
/// Tugas B.3.6: sesi yang dipulihkan hanya dipakai bila miliknya sama dengan
/// `last_user_id`, atau `last_user_id` belum ada (HP yang naik dari B.3.5
/// dalam keadaan masuk; akun itu dicatat sebagai pemilik).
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

    final repository = ref.watch(authRepositoryProvider);
    final accountData = ref.read(localAccountDataProvider);
    final restored = await repository.restoreSession();
    // Riverpod tetap memakai hasil build walaupun state sudah diganti
    // selama menunggu. Tanpa ini, pembacaan HP yang lambat (sesi lama atau
    // null) menimpa login yang baru saja berhasil.
    if (_signedInDuringRestore case final signedIn?) return signedIn;
    if (restored == null) return null;

    final accepted = await accountData.acceptRestored(restored.userId);
    if (_signedInDuringRestore case final signedIn?) return signedIn;
    if (!accepted) {
      await _discardForeignSession(repository, restored);
      return _signedInDuringRestore;
    }
    unawaited(_verifyRestored(restored));
    return restored;
  }

  /// Sesi yang dipulihkan milik akun selain `last_user_id` (tugas B.3.6,
  /// SY-14): tersimpan tanpa lewat penjaga ganti akun, misalnya aplikasi
  /// ditutup saat dialog penjaga terbuka. Sesi dihapus dan pengguna belum
  /// masuk, supaya data akun sebelumnya tidak terunggah ke akun itu.
  ///
  /// Bila penghapusan gagal, tetap belum masuk; pemeriksaan yang sama
  /// menolaknya lagi saat aplikasi dibuka berikutnya, dan login berikutnya
  /// menimpanya.
  Future<void> _discardForeignSession(
    AuthRepository repository,
    AuthSession restored,
  ) async {
    log(
      'Sesi tersimpan bukan milik pemilik data di HP; sesi diabaikan '
      '(userId ${restored.userId})',
      name: 'AuthSession',
    );
    try {
      await repository.logout();
    } on AuthFailure catch (failure) {
      log('Sesi asing gagal dihapus: $failure', name: 'AuthSession');
    }
  }

  /// Dipanggil setelah login berhasil; sesi sudah tersimpan di HP oleh
  /// repository.
  void signedIn(AuthSession session) {
    _signedInDuringRestore = session;
    state = AsyncData(session);
    ref.read(sessionNoticeProvider.notifier).clear();
  }

  /// Dipanggil setelah profil diubah (US-17, tugas P.1.3); [session] sudah
  /// disimpan di HP oleh repository. Berbeda dengan [signedIn]: state tidak
  /// melewati loading (router akan memantulkannya ke `/loading`) dan
  /// pemberitahuan sesi tidak disentuh.
  ///
  /// Diabaikan bila [session] bukan milik pengguna yang sedang masuk (sudah
  /// keluar atau berganti akun selama request), atau sesi sedang dikeluarkan
  /// karena 401: penghapusan yang sedang berjalan bisa menghapus token baru,
  /// jadi lebih aman berakhir keluar dengan pemberitahuan.
  void profileUpdated(AuthSession session) {
    if (_expiringToken != null) return;
    if (state.value?.userId != session.userId) return;
    state = AsyncData(session);
  }

  /// Menghapus sesi di HP, tanpa request ke server (tugas B.2.7). Hanya
  /// sesi: alur Keluar yang lengkap (kirim, hapus data dan pengingat, S7)
  /// ada di `SignOutViewModel` (B.3.6), yang memanggil ini di langkah
  /// terakhir.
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
  /// pengguna keluar, dan pemberitahuan diisi. Data langganan, antrean, dan
  /// pengingat tidak disentuh (K3 tetap berlaku untuk 401, SY-13).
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
