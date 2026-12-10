// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sign_out_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Batas waktu putaran sinkronisasi sebelum Keluar (tugas B.3.6). Setelah
/// itu putaran ditahan; request yang sedang berjalan masih ditunggu (paling
/// lama `ApiClient.receiveTimeout`). Test meng-override provider ini.

@ProviderFor(signOutSyncTimeout)
final signOutSyncTimeoutProvider = SignOutSyncTimeoutProvider._();

/// Batas waktu putaran sinkronisasi sebelum Keluar (tugas B.3.6). Setelah
/// itu putaran ditahan; request yang sedang berjalan masih ditunggu (paling
/// lama `ApiClient.receiveTimeout`). Test meng-override provider ini.

final class SignOutSyncTimeoutProvider
    extends $FunctionalProvider<Duration, Duration, Duration>
    with $Provider<Duration> {
  /// Batas waktu putaran sinkronisasi sebelum Keluar (tugas B.3.6). Setelah
  /// itu putaran ditahan; request yang sedang berjalan masih ditunggu (paling
  /// lama `ApiClient.receiveTimeout`). Test meng-override provider ini.
  SignOutSyncTimeoutProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'signOutSyncTimeoutProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$signOutSyncTimeoutHash();

  @$internal
  @override
  $ProviderElement<Duration> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Duration create(Ref ref) {
    return signOutSyncTimeout(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Duration value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Duration>(value),
    );
  }
}

String _$signOutSyncTimeoutHash() =>
    r'81038a32f7efe6d333ee0ed690b4ec1c4df64c7f';

/// Keluar atas kemauan sendiri (tugas B.3.6, S7 menggantikan K3, SY-11,
/// SY-12, architecture.md 7.4.6).
///
/// State `true` selama Keluar berjalan. `keepAlive`, karena layar Pengaturan
/// hilang (redirect ke Masuk) sebelum proses ini selesai.

@ProviderFor(SignOutViewModel)
final signOutViewModelProvider = SignOutViewModelProvider._();

/// Keluar atas kemauan sendiri (tugas B.3.6, S7 menggantikan K3, SY-11,
/// SY-12, architecture.md 7.4.6).
///
/// State `true` selama Keluar berjalan. `keepAlive`, karena layar Pengaturan
/// hilang (redirect ke Masuk) sebelum proses ini selesai.
final class SignOutViewModelProvider
    extends $NotifierProvider<SignOutViewModel, bool> {
  /// Keluar atas kemauan sendiri (tugas B.3.6, S7 menggantikan K3, SY-11,
  /// SY-12, architecture.md 7.4.6).
  ///
  /// State `true` selama Keluar berjalan. `keepAlive`, karena layar Pengaturan
  /// hilang (redirect ke Masuk) sebelum proses ini selesai.
  SignOutViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'signOutViewModelProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$signOutViewModelHash();

  @$internal
  @override
  SignOutViewModel create() => SignOutViewModel();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$signOutViewModelHash() => r'ae03811119e7b7a323006c10ef6bd52b8cc10743';

/// Keluar atas kemauan sendiri (tugas B.3.6, S7 menggantikan K3, SY-11,
/// SY-12, architecture.md 7.4.6).
///
/// State `true` selama Keluar berjalan. `keepAlive`, karena layar Pengaturan
/// hilang (redirect ke Masuk) sebelum proses ini selesai.

abstract class _$SignOutViewModel extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
