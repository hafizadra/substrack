// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'subscription_detail_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// ViewModel layar detail langganan [id] (US-05).
///
/// `build` mengikuti `watchAll`, jadi layar ikut berubah saat langganan
/// diubah, dan state menjadi `null` (tidak ditemukan) bila langganan itu
/// tidak ada atau sudah dihapus.

@ProviderFor(SubscriptionDetailViewModel)
final subscriptionDetailViewModelProvider =
    SubscriptionDetailViewModelFamily._();

/// ViewModel layar detail langganan [id] (US-05).
///
/// `build` mengikuti `watchAll`, jadi layar ikut berubah saat langganan
/// diubah, dan state menjadi `null` (tidak ditemukan) bila langganan itu
/// tidak ada atau sudah dihapus.
final class SubscriptionDetailViewModelProvider
    extends
        $StreamNotifierProvider<
          SubscriptionDetailViewModel,
          SubscriptionDetail?
        > {
  /// ViewModel layar detail langganan [id] (US-05).
  ///
  /// `build` mengikuti `watchAll`, jadi layar ikut berubah saat langganan
  /// diubah, dan state menjadi `null` (tidak ditemukan) bila langganan itu
  /// tidak ada atau sudah dihapus.
  SubscriptionDetailViewModelProvider._({
    required SubscriptionDetailViewModelFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'subscriptionDetailViewModelProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$subscriptionDetailViewModelHash();

  @override
  String toString() {
    return r'subscriptionDetailViewModelProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  SubscriptionDetailViewModel create() => SubscriptionDetailViewModel();

  @override
  bool operator ==(Object other) {
    return other is SubscriptionDetailViewModelProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$subscriptionDetailViewModelHash() =>
    r'e357914558b0232ba8adda7e2eddd45bc5ebf70e';

/// ViewModel layar detail langganan [id] (US-05).
///
/// `build` mengikuti `watchAll`, jadi layar ikut berubah saat langganan
/// diubah, dan state menjadi `null` (tidak ditemukan) bila langganan itu
/// tidak ada atau sudah dihapus.

final class SubscriptionDetailViewModelFamily extends $Family
    with
        $ClassFamilyOverride<
          SubscriptionDetailViewModel,
          AsyncValue<SubscriptionDetail?>,
          SubscriptionDetail?,
          Stream<SubscriptionDetail?>,
          int
        > {
  SubscriptionDetailViewModelFamily._()
    : super(
        retry: null,
        name: r'subscriptionDetailViewModelProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// ViewModel layar detail langganan [id] (US-05).
  ///
  /// `build` mengikuti `watchAll`, jadi layar ikut berubah saat langganan
  /// diubah, dan state menjadi `null` (tidak ditemukan) bila langganan itu
  /// tidak ada atau sudah dihapus.

  SubscriptionDetailViewModelProvider call(int id) =>
      SubscriptionDetailViewModelProvider._(argument: id, from: this);

  @override
  String toString() => r'subscriptionDetailViewModelProvider';
}

/// ViewModel layar detail langganan [id] (US-05).
///
/// `build` mengikuti `watchAll`, jadi layar ikut berubah saat langganan
/// diubah, dan state menjadi `null` (tidak ditemukan) bila langganan itu
/// tidak ada atau sudah dihapus.

abstract class _$SubscriptionDetailViewModel
    extends $StreamNotifier<SubscriptionDetail?> {
  late final _$args = ref.$arg as int;
  int get id => _$args;

  Stream<SubscriptionDetail?> build(int id);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<SubscriptionDetail?>, SubscriptionDetail?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<SubscriptionDetail?>, SubscriptionDetail?>,
              AsyncValue<SubscriptionDetail?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
