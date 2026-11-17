import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'database/app_database.dart';
import 'repositories/category_repository.dart';
import 'repositories/local_category_repository.dart';
import 'repositories/local_subscription_repository.dart';
import 'repositories/scheduling_subscription_repository.dart';
import 'repositories/subscription_repository.dart';
import 'services/local_notification_service.dart';
import 'services/notification_permission_service.dart';
import 'services/notification_service.dart';
import 'services/subscription_maintenance_service.dart';

part 'providers.g.dart';

// Satu-satunya tempat implementasi repository dipilih. Tahap 2 cukup
// mengganti isi provider repository di file ini; ViewModel tetap memakai
// tipe interface.

/// Database lokal. `keepAlive` agar hanya ada satu koneksi selama aplikasi
/// berjalan; test mengganti provider ini dengan `NativeDatabase.memory()`.
@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
}

/// Repository langganan. Dibungkus [SchedulingSubscriptionRepository] supaya
/// setiap simpan, ubah, dan hapus ikut memperbarui pengingat (tugas 6.2).
@Riverpod(keepAlive: true)
SubscriptionRepository subscriptionRepository(Ref ref) =>
    SchedulingSubscriptionRepository(
      LocalSubscriptionRepository(ref.watch(appDatabaseProvider)),
      ref.watch(notificationServiceProvider),
    );

@Riverpod(keepAlive: true)
CategoryRepository categoryRepository(Ref ref) =>
    LocalCategoryRepository(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
SubscriptionMaintenanceService subscriptionMaintenanceService(Ref ref) =>
    SubscriptionMaintenanceService(ref.watch(subscriptionRepositoryProvider));

/// Penjadwal notifikasi pengingat. `keepAlive` agar inisialisasi plugin dan
/// zona waktu hanya sekali; test mengganti provider ini dengan versi palsu.
@Riverpod(keepAlive: true)
NotificationService notificationService(Ref ref) =>
    LocalNotificationService(FlutterLocalNotificationsPlugin());

/// Penjaga dialog izin notifikasi agar hanya tampil sekali (BR-07, tugas
/// 6.2b).
@Riverpod(keepAlive: true)
NotificationPermissionService notificationPermissionService(Ref ref) =>
    NotificationPermissionService(ref.watch(notificationServiceProvider));
