// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// ViewModel layar Pengaturan. State: `true` selama notifikasi uji sedang
/// dijadwalkan. Pengaturan jarak pengingat bawaan menyusul di tugas 6.4.

@ProviderFor(SettingsViewModel)
final settingsViewModelProvider = SettingsViewModelProvider._();

/// ViewModel layar Pengaturan. State: `true` selama notifikasi uji sedang
/// dijadwalkan. Pengaturan jarak pengingat bawaan menyusul di tugas 6.4.
final class SettingsViewModelProvider
    extends $NotifierProvider<SettingsViewModel, bool> {
  /// ViewModel layar Pengaturan. State: `true` selama notifikasi uji sedang
  /// dijadwalkan. Pengaturan jarak pengingat bawaan menyusul di tugas 6.4.
  SettingsViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'settingsViewModelProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsViewModelHash();

  @$internal
  @override
  SettingsViewModel create() => SettingsViewModel();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$settingsViewModelHash() => r'aacccab0742ac5fe033cec2b72a95127731c106c';

/// ViewModel layar Pengaturan. State: `true` selama notifikasi uji sedang
/// dijadwalkan. Pengaturan jarak pengingat bawaan menyusul di tugas 6.4.

abstract class _$SettingsViewModel extends $Notifier<bool> {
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
