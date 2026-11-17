import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/providers.dart';
import 'today_provider.dart';

part 'daily_maintenance_provider.g.dart';

/// Menjalankan rutinitas harian (konversi trial BR-06, roll-forward BR-03,
/// lalu jadwal ulang semua pengingat BR-11) untuk tanggal [todayProvider].
///
/// Dinyalakan oleh `SubscriptionTrackerApp` saat aplikasi dimulai. Karena
/// provider ini me-`watch` [todayProvider], rutinitas berjalan lagi setiap
/// kali tanggal hari ini berganti, misalnya saat aplikasi kembali dari latar
/// belakang keesokan harinya. Di hari yang sama tidak berjalan ulang:
/// Riverpod tidak memberi tahu pendengar bila nilai baru `==` nilai lama.
@Riverpod(keepAlive: true)
Future<({int updated, int skipped})> dailyMaintenance(Ref ref) {
  final today = ref.watch(todayProvider);
  return ref.watch(subscriptionMaintenanceServiceProvider).run(today: today);
}
