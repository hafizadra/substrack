// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_session_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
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

@ProviderFor(AuthSessionNotifier)
final authSessionProvider = AuthSessionNotifierProvider._();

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
final class AuthSessionNotifierProvider
    extends $AsyncNotifierProvider<AuthSessionNotifier, AuthSession?> {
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
  AuthSessionNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authSessionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authSessionNotifierHash();

  @$internal
  @override
  AuthSessionNotifier create() => AuthSessionNotifier();
}

String _$authSessionNotifierHash() =>
    r'32f646b83a3f36a322a7ea76ba807b1c51bb6ac2';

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

abstract class _$AuthSessionNotifier extends $AsyncNotifier<AuthSession?> {
  FutureOr<AuthSession?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<AuthSession?>, AuthSession?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<AuthSession?>, AuthSession?>,
              AsyncValue<AuthSession?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Pemberitahuan di layar Masuk setelah sesi berakhir (tugas B.2.8).
///
/// Satu nilai, bukan antrean: beberapa 401 bersamaan tetap menghasilkan
/// satu pemberitahuan. Dikosongkan saat berhasil masuk atau keluar.

@ProviderFor(SessionNotice)
final sessionNoticeProvider = SessionNoticeProvider._();

/// Pemberitahuan di layar Masuk setelah sesi berakhir (tugas B.2.8).
///
/// Satu nilai, bukan antrean: beberapa 401 bersamaan tetap menghasilkan
/// satu pemberitahuan. Dikosongkan saat berhasil masuk atau keluar.
final class SessionNoticeProvider
    extends $NotifierProvider<SessionNotice, String?> {
  /// Pemberitahuan di layar Masuk setelah sesi berakhir (tugas B.2.8).
  ///
  /// Satu nilai, bukan antrean: beberapa 401 bersamaan tetap menghasilkan
  /// satu pemberitahuan. Dikosongkan saat berhasil masuk atau keluar.
  SessionNoticeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionNoticeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionNoticeHash();

  @$internal
  @override
  SessionNotice create() => SessionNotice();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$sessionNoticeHash() => r'1d40da8bf6283de67903f628187170373f9fac8f';

/// Pemberitahuan di layar Masuk setelah sesi berakhir (tugas B.2.8).
///
/// Satu nilai, bukan antrean: beberapa 401 bersamaan tetap menghasilkan
/// satu pemberitahuan. Dikosongkan saat berhasil masuk atau keluar.

abstract class _$SessionNotice extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
