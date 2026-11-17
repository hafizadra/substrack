// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'subscription_list_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// ViewModel tab Langganan (US-02, US-05).
///
/// `build` mengembalikan Stream, jadi setiap perubahan data di repository
/// langsung menjadi state baru dan daftar digambar ulang.

@ProviderFor(SubscriptionListViewModel)
final subscriptionListViewModelProvider = SubscriptionListViewModelProvider._();

/// ViewModel tab Langganan (US-02, US-05).
///
/// `build` mengembalikan Stream, jadi setiap perubahan data di repository
/// langsung menjadi state baru dan daftar digambar ulang.
final class SubscriptionListViewModelProvider
    extends
        $StreamNotifierProvider<
          SubscriptionListViewModel,
          List<SubscriptionListItem>
        > {
  /// ViewModel tab Langganan (US-02, US-05).
  ///
  /// `build` mengembalikan Stream, jadi setiap perubahan data di repository
  /// langsung menjadi state baru dan daftar digambar ulang.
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
    r'dcd9423db162584c0936430b3e60008c48a8401a';

/// ViewModel tab Langganan (US-02, US-05).
///
/// `build` mengembalikan Stream, jadi setiap perubahan data di repository
/// langsung menjadi state baru dan daftar digambar ulang.

abstract class _$SubscriptionListViewModel
    extends $StreamNotifier<List<SubscriptionListItem>> {
  Stream<List<SubscriptionListItem>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<List<SubscriptionListItem>>,
              List<SubscriptionListItem>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<SubscriptionListItem>>,
                List<SubscriptionListItem>
              >,
              AsyncValue<List<SubscriptionListItem>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
