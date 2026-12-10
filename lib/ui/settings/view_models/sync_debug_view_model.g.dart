// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_debug_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// ViewModel tombol debug "Sinkronkan" (tugas B.3.3, B.3.4): menjalankan
/// satu putaran lengkap (push lalu pull) sebelum ada pemicu otomatis
/// (B.3.5). Hanya tampil di mode debug.

@ProviderFor(SyncDebugViewModel)
final syncDebugViewModelProvider = SyncDebugViewModelProvider._();

/// ViewModel tombol debug "Sinkronkan" (tugas B.3.3, B.3.4): menjalankan
/// satu putaran lengkap (push lalu pull) sebelum ada pemicu otomatis
/// (B.3.5). Hanya tampil di mode debug.
final class SyncDebugViewModelProvider
    extends $NotifierProvider<SyncDebugViewModel, SyncDebugState> {
  /// ViewModel tombol debug "Sinkronkan" (tugas B.3.3, B.3.4): menjalankan
  /// satu putaran lengkap (push lalu pull) sebelum ada pemicu otomatis
  /// (B.3.5). Hanya tampil di mode debug.
  SyncDebugViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncDebugViewModelProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncDebugViewModelHash();

  @$internal
  @override
  SyncDebugViewModel create() => SyncDebugViewModel();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncDebugState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncDebugState>(value),
    );
  }
}

String _$syncDebugViewModelHash() =>
    r'64b315e8837b3e0e606b6efca5feed2aeff4c3df';

/// ViewModel tombol debug "Sinkronkan" (tugas B.3.3, B.3.4): menjalankan
/// satu putaran lengkap (push lalu pull) sebelum ada pemicu otomatis
/// (B.3.5). Hanya tampil di mode debug.

abstract class _$SyncDebugViewModel extends $Notifier<SyncDebugState> {
  SyncDebugState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SyncDebugState, SyncDebugState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SyncDebugState, SyncDebugState>,
              SyncDebugState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
