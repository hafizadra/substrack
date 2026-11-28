// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dashboard_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// ViewModel tab Dashboard (US-07).
///
/// Sama seperti daftar langganan, `build` mengembalikan Stream dari
/// `watchAll()`, jadi total ikut berubah setiap kali langganan ditambah,
/// diubah, atau dihapus (US-07 AC3).
///
/// Setiap daftar baru juga membaca penanda "pernah menyimpan langganan" dari
/// [SettingsService] untuk petunjuk Dashboard kosong (tugas 7.5b).

@ProviderFor(DashboardViewModel)
final dashboardViewModelProvider = DashboardViewModelProvider._();

/// ViewModel tab Dashboard (US-07).
///
/// Sama seperti daftar langganan, `build` mengembalikan Stream dari
/// `watchAll()`, jadi total ikut berubah setiap kali langganan ditambah,
/// diubah, atau dihapus (US-07 AC3).
///
/// Setiap daftar baru juga membaca penanda "pernah menyimpan langganan" dari
/// [SettingsService] untuk petunjuk Dashboard kosong (tugas 7.5b).
final class DashboardViewModelProvider
    extends $StreamNotifierProvider<DashboardViewModel, DashboardSummary> {
  /// ViewModel tab Dashboard (US-07).
  ///
  /// Sama seperti daftar langganan, `build` mengembalikan Stream dari
  /// `watchAll()`, jadi total ikut berubah setiap kali langganan ditambah,
  /// diubah, atau dihapus (US-07 AC3).
  ///
  /// Setiap daftar baru juga membaca penanda "pernah menyimpan langganan" dari
  /// [SettingsService] untuk petunjuk Dashboard kosong (tugas 7.5b).
  DashboardViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dashboardViewModelProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dashboardViewModelHash();

  @$internal
  @override
  DashboardViewModel create() => DashboardViewModel();
}

String _$dashboardViewModelHash() =>
    r'9187fd1b4703a06743be3f31a675623169c72979';

/// ViewModel tab Dashboard (US-07).
///
/// Sama seperti daftar langganan, `build` mengembalikan Stream dari
/// `watchAll()`, jadi total ikut berubah setiap kali langganan ditambah,
/// diubah, atau dihapus (US-07 AC3).
///
/// Setiap daftar baru juga membaca penanda "pernah menyimpan langganan" dari
/// [SettingsService] untuk petunjuk Dashboard kosong (tugas 7.5b).

abstract class _$DashboardViewModel extends $StreamNotifier<DashboardSummary> {
  Stream<DashboardSummary> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<DashboardSummary>, DashboardSummary>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<DashboardSummary>, DashboardSummary>,
              AsyncValue<DashboardSummary>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
