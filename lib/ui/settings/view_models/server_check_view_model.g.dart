// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'server_check_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// ViewModel tombol debug "Cek server" (tugas B.2.1). Gunanya saat demo
/// lewat hotspot: langsung terlihat apakah alamat yang tertanam masih benar.

@ProviderFor(ServerCheckViewModel)
final serverCheckViewModelProvider = ServerCheckViewModelProvider._();

/// ViewModel tombol debug "Cek server" (tugas B.2.1). Gunanya saat demo
/// lewat hotspot: langsung terlihat apakah alamat yang tertanam masih benar.
final class ServerCheckViewModelProvider
    extends $NotifierProvider<ServerCheckViewModel, ServerCheckState> {
  /// ViewModel tombol debug "Cek server" (tugas B.2.1). Gunanya saat demo
  /// lewat hotspot: langsung terlihat apakah alamat yang tertanam masih benar.
  ServerCheckViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'serverCheckViewModelProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$serverCheckViewModelHash();

  @$internal
  @override
  ServerCheckViewModel create() => ServerCheckViewModel();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ServerCheckState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ServerCheckState>(value),
    );
  }
}

String _$serverCheckViewModelHash() =>
    r'3652349c530d541b4e0efd939509ffc02947de6d';

/// ViewModel tombol debug "Cek server" (tugas B.2.1). Gunanya saat demo
/// lewat hotspot: langsung terlihat apakah alamat yang tertanam masih benar.

abstract class _$ServerCheckViewModel extends $Notifier<ServerCheckState> {
  ServerCheckState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ServerCheckState, ServerCheckState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ServerCheckState, ServerCheckState>,
              ServerCheckState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
