// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'daily_maintenance_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Menjalankan rutinitas harian (konversi trial BR-06, roll-forward BR-03,
/// lalu jadwal ulang semua pengingat BR-11) untuk tanggal [todayProvider].
///
/// Dinyalakan oleh `SubscriptionTrackerApp` saat aplikasi dimulai. Karena
/// provider ini me-`watch` [todayProvider], rutinitas berjalan lagi setiap
/// kali tanggal hari ini berganti, misalnya saat aplikasi kembali dari latar
/// belakang keesokan harinya. Di hari yang sama tidak berjalan ulang:
/// Riverpod tidak memberi tahu pendengar bila nilai baru `==` nilai lama.

@ProviderFor(dailyMaintenance)
final dailyMaintenanceProvider = DailyMaintenanceProvider._();

/// Menjalankan rutinitas harian (konversi trial BR-06, roll-forward BR-03,
/// lalu jadwal ulang semua pengingat BR-11) untuk tanggal [todayProvider].
///
/// Dinyalakan oleh `SubscriptionTrackerApp` saat aplikasi dimulai. Karena
/// provider ini me-`watch` [todayProvider], rutinitas berjalan lagi setiap
/// kali tanggal hari ini berganti, misalnya saat aplikasi kembali dari latar
/// belakang keesokan harinya. Di hari yang sama tidak berjalan ulang:
/// Riverpod tidak memberi tahu pendengar bila nilai baru `==` nilai lama.

final class DailyMaintenanceProvider
    extends
        $FunctionalProvider<
          AsyncValue<({int skipped, int updated})>,
          ({int skipped, int updated}),
          FutureOr<({int skipped, int updated})>
        >
    with
        $FutureModifier<({int skipped, int updated})>,
        $FutureProvider<({int skipped, int updated})> {
  /// Menjalankan rutinitas harian (konversi trial BR-06, roll-forward BR-03,
  /// lalu jadwal ulang semua pengingat BR-11) untuk tanggal [todayProvider].
  ///
  /// Dinyalakan oleh `SubscriptionTrackerApp` saat aplikasi dimulai. Karena
  /// provider ini me-`watch` [todayProvider], rutinitas berjalan lagi setiap
  /// kali tanggal hari ini berganti, misalnya saat aplikasi kembali dari latar
  /// belakang keesokan harinya. Di hari yang sama tidak berjalan ulang:
  /// Riverpod tidak memberi tahu pendengar bila nilai baru `==` nilai lama.
  DailyMaintenanceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dailyMaintenanceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dailyMaintenanceHash();

  @$internal
  @override
  $FutureProviderElement<({int skipped, int updated})> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<({int skipped, int updated})> create(Ref ref) {
    return dailyMaintenance(ref);
  }
}

String _$dailyMaintenanceHash() => r'016a7c46758de86dab756e4786812c30c26bc844';
