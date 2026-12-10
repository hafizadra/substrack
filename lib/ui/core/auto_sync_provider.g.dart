// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auto_sync_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Pemicu sinkronisasi yang bergantung pada sesi dan siklus hidup aplikasi
/// (tugas B.3.5, architecture.md 7.4.3). Dinyalakan oleh
/// `SubscriptionTrackerApp`; tidak melakukan apa pun bila
/// [syncTriggersEnabledProvider] `false`.
///
/// - **Saat dibuka** (sesi dipulihkan dari HP) dan **setelah masuk atau
///   daftar**: keduanya terlihat sebagai sesi yang berganti dari kosong
///   menjadi ada. Rutinitas harian ditunggu dulu, supaya hasilnya ikut
///   terkirim.
/// - **Keluar** (tombol atau 401): sinkronisasi yang masih menunggu
///   debounce dibatalkan.
/// - **Kembali dari latar belakang**: [resumed].

@ProviderFor(AutoSync)
final autoSyncProvider = AutoSyncProvider._();

/// Pemicu sinkronisasi yang bergantung pada sesi dan siklus hidup aplikasi
/// (tugas B.3.5, architecture.md 7.4.3). Dinyalakan oleh
/// `SubscriptionTrackerApp`; tidak melakukan apa pun bila
/// [syncTriggersEnabledProvider] `false`.
///
/// - **Saat dibuka** (sesi dipulihkan dari HP) dan **setelah masuk atau
///   daftar**: keduanya terlihat sebagai sesi yang berganti dari kosong
///   menjadi ada. Rutinitas harian ditunggu dulu, supaya hasilnya ikut
///   terkirim.
/// - **Keluar** (tombol atau 401): sinkronisasi yang masih menunggu
///   debounce dibatalkan.
/// - **Kembali dari latar belakang**: [resumed].
final class AutoSyncProvider extends $NotifierProvider<AutoSync, void> {
  /// Pemicu sinkronisasi yang bergantung pada sesi dan siklus hidup aplikasi
  /// (tugas B.3.5, architecture.md 7.4.3). Dinyalakan oleh
  /// `SubscriptionTrackerApp`; tidak melakukan apa pun bila
  /// [syncTriggersEnabledProvider] `false`.
  ///
  /// - **Saat dibuka** (sesi dipulihkan dari HP) dan **setelah masuk atau
  ///   daftar**: keduanya terlihat sebagai sesi yang berganti dari kosong
  ///   menjadi ada. Rutinitas harian ditunggu dulu, supaya hasilnya ikut
  ///   terkirim.
  /// - **Keluar** (tombol atau 401): sinkronisasi yang masih menunggu
  ///   debounce dibatalkan.
  /// - **Kembali dari latar belakang**: [resumed].
  AutoSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'autoSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$autoSyncHash();

  @$internal
  @override
  AutoSync create() => AutoSync();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$autoSyncHash() => r'083ab79fe353de7bd76b3054f43eda6714fbb28e';

/// Pemicu sinkronisasi yang bergantung pada sesi dan siklus hidup aplikasi
/// (tugas B.3.5, architecture.md 7.4.3). Dinyalakan oleh
/// `SubscriptionTrackerApp`; tidak melakukan apa pun bila
/// [syncTriggersEnabledProvider] `false`.
///
/// - **Saat dibuka** (sesi dipulihkan dari HP) dan **setelah masuk atau
///   daftar**: keduanya terlihat sebagai sesi yang berganti dari kosong
///   menjadi ada. Rutinitas harian ditunggu dulu, supaya hasilnya ikut
///   terkirim.
/// - **Keluar** (tombol atau 401): sinkronisasi yang masih menunggu
///   debounce dibatalkan.
/// - **Kembali dari latar belakang**: [resumed].

abstract class _$AutoSync extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Pemberitahuan sinkronisasi untuk SnackBar global di `SubscriptionTrackerApp`
/// (tugas B.3.5): "… dari perangkat lain" dan unggah pertama (SY-2).

@ProviderFor(syncMessages)
final syncMessagesProvider = SyncMessagesProvider._();

/// Pemberitahuan sinkronisasi untuk SnackBar global di `SubscriptionTrackerApp`
/// (tugas B.3.5): "… dari perangkat lain" dan unggah pertama (SY-2).

final class SyncMessagesProvider
    extends
        $FunctionalProvider<
          AsyncValue<SyncMessage>,
          SyncMessage,
          Stream<SyncMessage>
        >
    with $FutureModifier<SyncMessage>, $StreamProvider<SyncMessage> {
  /// Pemberitahuan sinkronisasi untuk SnackBar global di `SubscriptionTrackerApp`
  /// (tugas B.3.5): "… dari perangkat lain" dan unggah pertama (SY-2).
  SyncMessagesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncMessagesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncMessagesHash();

  @$internal
  @override
  $StreamProviderElement<SyncMessage> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<SyncMessage> create(Ref ref) {
    return syncMessages(ref);
  }
}

String _$syncMessagesHash() => r'97f67fc18288f34134377068ca7c82e3b702ef1c';
