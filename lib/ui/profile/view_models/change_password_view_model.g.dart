// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'change_password_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// ViewModel layar ganti password (US-17 PR-3, PR-6, PR-8, tugas P.1.4).
///
/// Dua kolom saja, tanpa "Ulangi password" (K6). Bentuknya sama dengan
/// `EditDisplayNameViewModel`, ditambah tahanan sinkronisasi (risiko R6).

@ProviderFor(ChangePasswordViewModel)
final changePasswordViewModelProvider = ChangePasswordViewModelProvider._();

/// ViewModel layar ganti password (US-17 PR-3, PR-6, PR-8, tugas P.1.4).
///
/// Dua kolom saja, tanpa "Ulangi password" (K6). Bentuknya sama dengan
/// `EditDisplayNameViewModel`, ditambah tahanan sinkronisasi (risiko R6).
final class ChangePasswordViewModelProvider
    extends $NotifierProvider<ChangePasswordViewModel, ProfileFormState> {
  /// ViewModel layar ganti password (US-17 PR-3, PR-6, PR-8, tugas P.1.4).
  ///
  /// Dua kolom saja, tanpa "Ulangi password" (K6). Bentuknya sama dengan
  /// `EditDisplayNameViewModel`, ditambah tahanan sinkronisasi (risiko R6).
  ChangePasswordViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'changePasswordViewModelProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$changePasswordViewModelHash();

  @$internal
  @override
  ChangePasswordViewModel create() => ChangePasswordViewModel();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProfileFormState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProfileFormState>(value),
    );
  }
}

String _$changePasswordViewModelHash() =>
    r'2e371d85fd171d7857ef84b0d4400255ddc11839';

/// ViewModel layar ganti password (US-17 PR-3, PR-6, PR-8, tugas P.1.4).
///
/// Dua kolom saja, tanpa "Ulangi password" (K6). Bentuknya sama dengan
/// `EditDisplayNameViewModel`, ditambah tahanan sinkronisasi (risiko R6).

abstract class _$ChangePasswordViewModel extends $Notifier<ProfileFormState> {
  ProfileFormState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ProfileFormState, ProfileFormState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ProfileFormState, ProfileFormState>,
              ProfileFormState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
