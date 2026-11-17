// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'subscription_list_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// ViewModel tab Langganan (US-02, US-05, US-06 AC2).
///
/// `build` mengembalikan Stream, jadi setiap perubahan data di repository
/// langsung menjadi state baru dan daftar digambar ulang. Penyaringan
/// "Aktif | Tidak aktif" dilakukan di sini, bukan di View.

@ProviderFor(SubscriptionListViewModel)
final subscriptionListViewModelProvider = SubscriptionListViewModelProvider._();

/// ViewModel tab Langganan (US-02, US-05, US-06 AC2).
///
/// `build` mengembalikan Stream, jadi setiap perubahan data di repository
/// langsung menjadi state baru dan daftar digambar ulang. Penyaringan
/// "Aktif | Tidak aktif" dilakukan di sini, bukan di View.
final class SubscriptionListViewModelProvider
    extends
        $StreamNotifierProvider<
          SubscriptionListViewModel,
          SubscriptionListState
        > {
  /// ViewModel tab Langganan (US-02, US-05, US-06 AC2).
  ///
  /// `build` mengembalikan Stream, jadi setiap perubahan data di repository
  /// langsung menjadi state baru dan daftar digambar ulang. Penyaringan
  /// "Aktif | Tidak aktif" dilakukan di sini, bukan di View.
  SubscriptionListViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subscriptionListViewModelProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subscriptionListViewModelHash();

  @$internal
  @override
  SubscriptionListViewModel create() => SubscriptionListViewModel();
}

String _$subscriptionListViewModelHash() =>
    r'eead9a4bdec355951e64f525e5a8e3efac126a5d';

/// ViewModel tab Langganan (US-02, US-05, US-06 AC2).
///
/// `build` mengembalikan Stream, jadi setiap perubahan data di repository
/// langsung menjadi state baru dan daftar digambar ulang. Penyaringan
/// "Aktif | Tidak aktif" dilakukan di sini, bukan di View.

abstract class _$SubscriptionListViewModel
    extends $StreamNotifier<SubscriptionListState> {
  Stream<SubscriptionListState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<SubscriptionListState>, SubscriptionListState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<SubscriptionListState>,
                SubscriptionListState
              >,
              AsyncValue<SubscriptionListState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
