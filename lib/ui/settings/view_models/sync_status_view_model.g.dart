// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_status_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Status sinkron untuk bagian Akun: jumlah belum terkirim dan gagal (terus
/// dipantau dari database) dan waktu sinkron terakhir (dari shared_preferences,
/// lalu dari setiap putaran tuntas).
///
/// `StreamNotifier`, karena isinya terus berubah selama layar terbuka.

@ProviderFor(SyncStatusViewModel)
final syncStatusViewModelProvider = SyncStatusViewModelProvider._();

/// Status sinkron untuk bagian Akun: jumlah belum terkirim dan gagal (terus
/// dipantau dari database) dan waktu sinkron terakhir (dari shared_preferences,
/// lalu dari setiap putaran tuntas).
///
/// `StreamNotifier`, karena isinya terus berubah selama layar terbuka.
final class SyncStatusViewModelProvider
    extends $StreamNotifierProvider<SyncStatusViewModel, SyncStatus> {
  /// Status sinkron untuk bagian Akun: jumlah belum terkirim dan gagal (terus
  /// dipantau dari database) dan waktu sinkron terakhir (dari shared_preferences,
  /// lalu dari setiap putaran tuntas).
  ///
  /// `StreamNotifier`, karena isinya terus berubah selama layar terbuka.
  SyncStatusViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncStatusViewModelProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncStatusViewModelHash();

  @$internal
  @override
  SyncStatusViewModel create() => SyncStatusViewModel();
}

String _$syncStatusViewModelHash() =>
    r'c68f1fb985b29e95315b5880d20e0f4ac9bcfdad';

/// Status sinkron untuk bagian Akun: jumlah belum terkirim dan gagal (terus
/// dipantau dari database) dan waktu sinkron terakhir (dari shared_preferences,
/// lalu dari setiap putaran tuntas).
///
/// `StreamNotifier`, karena isinya terus berubah selama layar terbuka.

abstract class _$SyncStatusViewModel extends $StreamNotifier<SyncStatus> {
  Stream<SyncStatus> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<SyncStatus>, SyncStatus>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<SyncStatus>, SyncStatus>,
              AsyncValue<SyncStatus>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// ViewModel tombol "Sinkronkan sekarang" (SY-10). `Notifier` biasa: tidak
/// memuat data saat dibuka, proses kirim dicatat di [SyncNowState.isSyncing].

@ProviderFor(SyncNowViewModel)
final syncNowViewModelProvider = SyncNowViewModelProvider._();

/// ViewModel tombol "Sinkronkan sekarang" (SY-10). `Notifier` biasa: tidak
/// memuat data saat dibuka, proses kirim dicatat di [SyncNowState.isSyncing].
final class SyncNowViewModelProvider
    extends $NotifierProvider<SyncNowViewModel, SyncNowState> {
  /// ViewModel tombol "Sinkronkan sekarang" (SY-10). `Notifier` biasa: tidak
  /// memuat data saat dibuka, proses kirim dicatat di [SyncNowState.isSyncing].
  SyncNowViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncNowViewModelProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncNowViewModelHash();

  @$internal
  @override
  SyncNowViewModel create() => SyncNowViewModel();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncNowState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncNowState>(value),
    );
  }
}

String _$syncNowViewModelHash() => r'12a7499f4458486c4ebd36f855cba7acb8d0ef8f';

/// ViewModel tombol "Sinkronkan sekarang" (SY-10). `Notifier` biasa: tidak
/// memuat data saat dibuka, proses kirim dicatat di [SyncNowState.isSyncing].

abstract class _$SyncNowViewModel extends $Notifier<SyncNowState> {
  SyncNowState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SyncNowState, SyncNowState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SyncNowState, SyncNowState>,
              SyncNowState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
