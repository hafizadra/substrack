// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'subscription_form_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// ViewModel form tambah langganan (US-02).
///
/// `build` memuat kategori, jadi state awalnya loading. Setelah itu setiap
/// pilihan pengguna menjadi state baru lewat method `set...`.

@ProviderFor(SubscriptionFormViewModel)
final subscriptionFormViewModelProvider = SubscriptionFormViewModelProvider._();

/// ViewModel form tambah langganan (US-02).
///
/// `build` memuat kategori, jadi state awalnya loading. Setelah itu setiap
/// pilihan pengguna menjadi state baru lewat method `set...`.
final class SubscriptionFormViewModelProvider
    extends
        $AsyncNotifierProvider<
          SubscriptionFormViewModel,
          SubscriptionFormState
        > {
  /// ViewModel form tambah langganan (US-02).
  ///
  /// `build` memuat kategori, jadi state awalnya loading. Setelah itu setiap
  /// pilihan pengguna menjadi state baru lewat method `set...`.
  SubscriptionFormViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subscriptionFormViewModelProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subscriptionFormViewModelHash();

  @$internal
  @override
  SubscriptionFormViewModel create() => SubscriptionFormViewModel();
}

String _$subscriptionFormViewModelHash() =>
    r'f647f41e1714db38e68afe0bb1d795eda5f50f4d';

/// ViewModel form tambah langganan (US-02).
///
/// `build` memuat kategori, jadi state awalnya loading. Setelah itu setiap
/// pilihan pengguna menjadi state baru lewat method `set...`.

abstract class _$SubscriptionFormViewModel
    extends $AsyncNotifier<SubscriptionFormState> {
  FutureOr<SubscriptionFormState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<SubscriptionFormState>, SubscriptionFormState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<SubscriptionFormState>,
                SubscriptionFormState
              >,
              AsyncValue<SubscriptionFormState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
