// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'change_email_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// ViewModel layar ganti email (US-17 PR-3, PR-4, tugas P.1.4). Bentuknya
/// sama dengan `EditDisplayNameViewModel`.
///
/// Token tetap berlaku setelah ganti email (P6), jadi sinkronisasi tidak
/// perlu ditahan.

@ProviderFor(ChangeEmailViewModel)
final changeEmailViewModelProvider = ChangeEmailViewModelProvider._();

/// ViewModel layar ganti email (US-17 PR-3, PR-4, tugas P.1.4). Bentuknya
/// sama dengan `EditDisplayNameViewModel`.
///
/// Token tetap berlaku setelah ganti email (P6), jadi sinkronisasi tidak
/// perlu ditahan.
final class ChangeEmailViewModelProvider
    extends $NotifierProvider<ChangeEmailViewModel, ProfileFormState> {
  /// ViewModel layar ganti email (US-17 PR-3, PR-4, tugas P.1.4). Bentuknya
  /// sama dengan `EditDisplayNameViewModel`.
  ///
  /// Token tetap berlaku setelah ganti email (P6), jadi sinkronisasi tidak
  /// perlu ditahan.
  ChangeEmailViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'changeEmailViewModelProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$changeEmailViewModelHash();

  @$internal
  @override
  ChangeEmailViewModel create() => ChangeEmailViewModel();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProfileFormState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProfileFormState>(value),
    );
  }
}

String _$changeEmailViewModelHash() =>
    r'dfaf2943ce28ea4b502ce76843ffc03481d45b7b';

/// ViewModel layar ganti email (US-17 PR-3, PR-4, tugas P.1.4). Bentuknya
/// sama dengan `EditDisplayNameViewModel`.
///
/// Token tetap berlaku setelah ganti email (P6), jadi sinkronisasi tidak
/// perlu ditahan.

abstract class _$ChangeEmailViewModel extends $Notifier<ProfileFormState> {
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
