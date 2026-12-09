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
/// Router membaca sesi ini untuk redirect login wajib (B.2.7). Alasan keluar
/// (sesi berakhir) ditambahkan di B.2.8.

@ProviderFor(AuthSessionNotifier)
final authSessionProvider = AuthSessionNotifierProvider._();

/// Sesi yang sedang aktif di aplikasi (US-01, tugas B.2.5).
///
/// `null` = belum masuk. Saat pertama dibaca, sesi dipulihkan dari HP lewat
/// `restoreSession` (tanpa request ke server, tidak pernah melempar).
/// `keepAlive`: sesi tetap diingat walaupun tidak ada layar yang membacanya.
///
/// Router membaca sesi ini untuk redirect login wajib (B.2.7). Alasan keluar
/// (sesi berakhir) ditambahkan di B.2.8.
final class AuthSessionNotifierProvider
    extends $AsyncNotifierProvider<AuthSessionNotifier, AuthSession?> {
  /// Sesi yang sedang aktif di aplikasi (US-01, tugas B.2.5).
  ///
  /// `null` = belum masuk. Saat pertama dibaca, sesi dipulihkan dari HP lewat
  /// `restoreSession` (tanpa request ke server, tidak pernah melempar).
  /// `keepAlive`: sesi tetap diingat walaupun tidak ada layar yang membacanya.
  ///
  /// Router membaca sesi ini untuk redirect login wajib (B.2.7). Alasan keluar
  /// (sesi berakhir) ditambahkan di B.2.8.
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
    r'b0f5a4d9a80ffc433b498f0c97c576fcf6198602';

/// Sesi yang sedang aktif di aplikasi (US-01, tugas B.2.5).
///
/// `null` = belum masuk. Saat pertama dibaca, sesi dipulihkan dari HP lewat
/// `restoreSession` (tanpa request ke server, tidak pernah melempar).
/// `keepAlive`: sesi tetap diingat walaupun tidak ada layar yang membacanya.
///
/// Router membaca sesi ini untuk redirect login wajib (B.2.7). Alasan keluar
/// (sesi berakhir) ditambahkan di B.2.8.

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
