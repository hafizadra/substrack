// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'edit_display_name_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// ViewModel layar ubah nama tampilan (US-17 PR-2, tugas P.1.4).
///
/// `Notifier` biasa (form tanpa data yang dimuat saat dibuka, AGENTS.md),
/// `autoDispose` bawaan `@riverpod`. Isian disimpan di sini lewat
/// [nameChanged], dan [submit] memvalidasinya sendiri, supaya tombol Simpan
/// cukup memanggil [submit] (T1, keputusan K3).

@ProviderFor(EditDisplayNameViewModel)
final editDisplayNameViewModelProvider = EditDisplayNameViewModelProvider._();

/// ViewModel layar ubah nama tampilan (US-17 PR-2, tugas P.1.4).
///
/// `Notifier` biasa (form tanpa data yang dimuat saat dibuka, AGENTS.md),
/// `autoDispose` bawaan `@riverpod`. Isian disimpan di sini lewat
/// [nameChanged], dan [submit] memvalidasinya sendiri, supaya tombol Simpan
/// cukup memanggil [submit] (T1, keputusan K3).
final class EditDisplayNameViewModelProvider
    extends $NotifierProvider<EditDisplayNameViewModel, ProfileFormState> {
  /// ViewModel layar ubah nama tampilan (US-17 PR-2, tugas P.1.4).
  ///
  /// `Notifier` biasa (form tanpa data yang dimuat saat dibuka, AGENTS.md),
  /// `autoDispose` bawaan `@riverpod`. Isian disimpan di sini lewat
  /// [nameChanged], dan [submit] memvalidasinya sendiri, supaya tombol Simpan
  /// cukup memanggil [submit] (T1, keputusan K3).
  EditDisplayNameViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'editDisplayNameViewModelProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$editDisplayNameViewModelHash();

  @$internal
  @override
  EditDisplayNameViewModel create() => EditDisplayNameViewModel();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProfileFormState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProfileFormState>(value),
    );
  }
}

String _$editDisplayNameViewModelHash() =>
    r'7f9477f30982d3d8593432efc2811fc7aefd98f1';

/// ViewModel layar ubah nama tampilan (US-17 PR-2, tugas P.1.4).
///
/// `Notifier` biasa (form tanpa data yang dimuat saat dibuka, AGENTS.md),
/// `autoDispose` bawaan `@riverpod`. Isian disimpan di sini lewat
/// [nameChanged], dan [submit] memvalidasinya sendiri, supaya tombol Simpan
/// cukup memanggil [submit] (T1, keputusan K3).

abstract class _$EditDisplayNameViewModel extends $Notifier<ProfileFormState> {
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
