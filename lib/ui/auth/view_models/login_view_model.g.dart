// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'login_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// ViewModel layar Masuk (US-01, tugas B.2.5).
///
/// `Notifier` biasa, bukan `AsyncNotifier`: layar ini tidak memuat data apa
/// pun saat dibuka. Proses mengirim dicatat di [LoginState.isSubmitting].

@ProviderFor(LoginViewModel)
final loginViewModelProvider = LoginViewModelProvider._();

/// ViewModel layar Masuk (US-01, tugas B.2.5).
///
/// `Notifier` biasa, bukan `AsyncNotifier`: layar ini tidak memuat data apa
/// pun saat dibuka. Proses mengirim dicatat di [LoginState.isSubmitting].
final class LoginViewModelProvider
    extends $NotifierProvider<LoginViewModel, LoginState> {
  /// ViewModel layar Masuk (US-01, tugas B.2.5).
  ///
  /// `Notifier` biasa, bukan `AsyncNotifier`: layar ini tidak memuat data apa
  /// pun saat dibuka. Proses mengirim dicatat di [LoginState.isSubmitting].
  LoginViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'loginViewModelProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$loginViewModelHash();

  @$internal
  @override
  LoginViewModel create() => LoginViewModel();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LoginState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LoginState>(value),
    );
  }
}

String _$loginViewModelHash() => r'3b9720537399c85ca9c6677172dd926e0cc29e8b';

/// ViewModel layar Masuk (US-01, tugas B.2.5).
///
/// `Notifier` biasa, bukan `AsyncNotifier`: layar ini tidak memuat data apa
/// pun saat dibuka. Proses mengirim dicatat di [LoginState.isSubmitting].

abstract class _$LoginViewModel extends $Notifier<LoginState> {
  LoginState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<LoginState, LoginState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<LoginState, LoginState>,
              LoginState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
