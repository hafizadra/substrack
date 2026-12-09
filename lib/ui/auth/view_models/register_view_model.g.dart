// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'register_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// ViewModel layar Daftar (US-01, tugas B.2.6): daftar lalu login otomatis.
///
/// `Notifier` biasa, sama seperti layar Masuk: tidak ada data yang dimuat
/// saat layar dibuka.

@ProviderFor(RegisterViewModel)
final registerViewModelProvider = RegisterViewModelProvider._();

/// ViewModel layar Daftar (US-01, tugas B.2.6): daftar lalu login otomatis.
///
/// `Notifier` biasa, sama seperti layar Masuk: tidak ada data yang dimuat
/// saat layar dibuka.
final class RegisterViewModelProvider
    extends $NotifierProvider<RegisterViewModel, RegisterState> {
  /// ViewModel layar Daftar (US-01, tugas B.2.6): daftar lalu login otomatis.
  ///
  /// `Notifier` biasa, sama seperti layar Masuk: tidak ada data yang dimuat
  /// saat layar dibuka.
  RegisterViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'registerViewModelProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$registerViewModelHash();

  @$internal
  @override
  RegisterViewModel create() => RegisterViewModel();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RegisterState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RegisterState>(value),
    );
  }
}

String _$registerViewModelHash() => r'98e595c7e991fcbbc6b36bce208d088ece6a0092';

/// ViewModel layar Daftar (US-01, tugas B.2.6): daftar lalu login otomatis.
///
/// `Notifier` biasa, sama seperti layar Masuk: tidak ada data yang dimuat
/// saat layar dibuka.

abstract class _$RegisterViewModel extends $Notifier<RegisterState> {
  RegisterState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<RegisterState, RegisterState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<RegisterState, RegisterState>,
              RegisterState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
