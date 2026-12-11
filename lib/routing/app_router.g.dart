// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_router.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Router aplikasi, dengan login wajib (K2, tugas B.2.7).
///
/// Router dibuat sekali (`keepAlive`). Sesi tidak di-`watch`, karena itu
/// membuat router baru dan riwayat tab hilang. Sebagai gantinya, perubahan
/// sesi menyentuh [ValueNotifier] yang dipasang sebagai `refreshListenable`,
/// sehingga router memeriksa ulang `redirect`.

@ProviderFor(appRouter)
final appRouterProvider = AppRouterProvider._();

/// Router aplikasi, dengan login wajib (K2, tugas B.2.7).
///
/// Router dibuat sekali (`keepAlive`). Sesi tidak di-`watch`, karena itu
/// membuat router baru dan riwayat tab hilang. Sebagai gantinya, perubahan
/// sesi menyentuh [ValueNotifier] yang dipasang sebagai `refreshListenable`,
/// sehingga router memeriksa ulang `redirect`.

final class AppRouterProvider
    extends $FunctionalProvider<GoRouter, GoRouter, GoRouter>
    with $Provider<GoRouter> {
  /// Router aplikasi, dengan login wajib (K2, tugas B.2.7).
  ///
  /// Router dibuat sekali (`keepAlive`). Sesi tidak di-`watch`, karena itu
  /// membuat router baru dan riwayat tab hilang. Sebagai gantinya, perubahan
  /// sesi menyentuh [ValueNotifier] yang dipasang sebagai `refreshListenable`,
  /// sehingga router memeriksa ulang `redirect`.
  AppRouterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appRouterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appRouterHash();

  @$internal
  @override
  $ProviderElement<GoRouter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GoRouter create(Ref ref) {
    return appRouter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoRouter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoRouter>(value),
    );
  }
}

String _$appRouterHash() => r'250fd62cee158691b8a808ba355bbd5905d2e353';
