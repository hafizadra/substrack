// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'today_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Tanggal hari ini tanpa jam (lihat [dateOnly]), untuk menghitung sisa hari.
///
/// ViewModel membaca provider ini, bukan `DateTime.now()`, supaya test bisa
/// memakai tanggal tetap lewat `todayProvider.overrideWithValue(...)`.
///
/// Nilainya dihitung sekali selama provider hidup, jadi tidak berganti sendiri
/// saat lewat tengah malam (lihat docs/progress.md, tugas 3.1).

@ProviderFor(today)
final todayProvider = TodayProvider._();

/// Tanggal hari ini tanpa jam (lihat [dateOnly]), untuk menghitung sisa hari.
///
/// ViewModel membaca provider ini, bukan `DateTime.now()`, supaya test bisa
/// memakai tanggal tetap lewat `todayProvider.overrideWithValue(...)`.
///
/// Nilainya dihitung sekali selama provider hidup, jadi tidak berganti sendiri
/// saat lewat tengah malam (lihat docs/progress.md, tugas 3.1).

final class TodayProvider
    extends $FunctionalProvider<DateTime, DateTime, DateTime>
    with $Provider<DateTime> {
  /// Tanggal hari ini tanpa jam (lihat [dateOnly]), untuk menghitung sisa hari.
  ///
  /// ViewModel membaca provider ini, bukan `DateTime.now()`, supaya test bisa
  /// memakai tanggal tetap lewat `todayProvider.overrideWithValue(...)`.
  ///
  /// Nilainya dihitung sekali selama provider hidup, jadi tidak berganti sendiri
  /// saat lewat tengah malam (lihat docs/progress.md, tugas 3.1).
  TodayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todayProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todayHash();

  @$internal
  @override
  $ProviderElement<DateTime> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DateTime create(Ref ref) {
    return today(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime>(value),
    );
  }
}

String _$todayHash() => r'ae866eb498142ff730a4f2130ab772b96940bacb';
