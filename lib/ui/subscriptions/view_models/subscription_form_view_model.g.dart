// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'subscription_form_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// ViewModel form tambah (US-02) dan ubah (US-05 AC1) langganan.
///
/// Family dengan parameter [id]: `null` = tambah, angka = ubah langganan itu.
/// `build` memuat kategori (dan langganan di mode ubah), jadi state awalnya
/// loading. Hasil `null` berarti langganan yang diubah tidak ditemukan.
/// Setelah itu setiap pilihan pengguna menjadi state baru lewat method
/// `set...`.

@ProviderFor(SubscriptionFormViewModel)
final subscriptionFormViewModelProvider = SubscriptionFormViewModelFamily._();

/// ViewModel form tambah (US-02) dan ubah (US-05 AC1) langganan.
///
/// Family dengan parameter [id]: `null` = tambah, angka = ubah langganan itu.
/// `build` memuat kategori (dan langganan di mode ubah), jadi state awalnya
/// loading. Hasil `null` berarti langganan yang diubah tidak ditemukan.
/// Setelah itu setiap pilihan pengguna menjadi state baru lewat method
/// `set...`.
final class SubscriptionFormViewModelProvider
    extends
        $AsyncNotifierProvider<
          SubscriptionFormViewModel,
          SubscriptionFormState?
        > {
  /// ViewModel form tambah (US-02) dan ubah (US-05 AC1) langganan.
  ///
  /// Family dengan parameter [id]: `null` = tambah, angka = ubah langganan itu.
  /// `build` memuat kategori (dan langganan di mode ubah), jadi state awalnya
  /// loading. Hasil `null` berarti langganan yang diubah tidak ditemukan.
  /// Setelah itu setiap pilihan pengguna menjadi state baru lewat method
  /// `set...`.
  SubscriptionFormViewModelProvider._({
    required SubscriptionFormViewModelFamily super.from,
    required int? super.argument,
  }) : super(
         retry: null,
         name: r'subscriptionFormViewModelProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$subscriptionFormViewModelHash();

  @override
  String toString() {
    return r'subscriptionFormViewModelProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  SubscriptionFormViewModel create() => SubscriptionFormViewModel();

  @override
  bool operator ==(Object other) {
    return other is SubscriptionFormViewModelProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$subscriptionFormViewModelHash() =>
    r'4c7c6798e49ac728f22fc716d77b9428e27cadf5';

/// ViewModel form tambah (US-02) dan ubah (US-05 AC1) langganan.
///
/// Family dengan parameter [id]: `null` = tambah, angka = ubah langganan itu.
/// `build` memuat kategori (dan langganan di mode ubah), jadi state awalnya
/// loading. Hasil `null` berarti langganan yang diubah tidak ditemukan.
/// Setelah itu setiap pilihan pengguna menjadi state baru lewat method
/// `set...`.

final class SubscriptionFormViewModelFamily extends $Family
    with
        $ClassFamilyOverride<
          SubscriptionFormViewModel,
          AsyncValue<SubscriptionFormState?>,
          SubscriptionFormState?,
          FutureOr<SubscriptionFormState?>,
          int?
        > {
  SubscriptionFormViewModelFamily._()
    : super(
        retry: null,
        name: r'subscriptionFormViewModelProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// ViewModel form tambah (US-02) dan ubah (US-05 AC1) langganan.
  ///
  /// Family dengan parameter [id]: `null` = tambah, angka = ubah langganan itu.
  /// `build` memuat kategori (dan langganan di mode ubah), jadi state awalnya
  /// loading. Hasil `null` berarti langganan yang diubah tidak ditemukan.
  /// Setelah itu setiap pilihan pengguna menjadi state baru lewat method
  /// `set...`.

  SubscriptionFormViewModelProvider call(int? id) =>
      SubscriptionFormViewModelProvider._(argument: id, from: this);

  @override
  String toString() => r'subscriptionFormViewModelProvider';
}

/// ViewModel form tambah (US-02) dan ubah (US-05 AC1) langganan.
///
/// Family dengan parameter [id]: `null` = tambah, angka = ubah langganan itu.
/// `build` memuat kategori (dan langganan di mode ubah), jadi state awalnya
/// loading. Hasil `null` berarti langganan yang diubah tidak ditemukan.
/// Setelah itu setiap pilihan pengguna menjadi state baru lewat method
/// `set...`.

abstract class _$SubscriptionFormViewModel
    extends $AsyncNotifier<SubscriptionFormState?> {
  late final _$args = ref.$arg as int?;
  int? get id => _$args;

  FutureOr<SubscriptionFormState?> build(int? id);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<SubscriptionFormState?>, SubscriptionFormState?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<SubscriptionFormState?>,
                SubscriptionFormState?
              >,
              AsyncValue<SubscriptionFormState?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
